import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'models.dart';

const int kMaxServicings = 8; // sheets PPOS 1..8 exist in the template
const int kMaxPerJobSheet = 10; // 10 job slots per JOBS sheet
const int kMaxJobSheets = 2; // sheets JOBS 1..2 exist in the template

String _esc(String t) {
  return t
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}

/// Holds the XML text of each worksheet (sheet1.xml ... sheet10.xml) and writes text into cells.
/// Sheet numbers: PPOS 1..8 are 1..8, JOBS 1..2 are 9..10.
class _Filler {
  final Map<int, String> sheets = {};

  void put(int n, String addr, String value) {
    final v = value.trim();
    if (v.isEmpty) {
      return;
    }
    final xml = sheets[n];
    if (xml == null) {
      return;
    }
    final re = RegExp('<c r="$addr"([^>]*?)(?:/>|>.*?</c>)', dotAll: true);
    sheets[n] = xml.replaceFirstMapped(re, (m) {
      final attrs = (m.group(1) ?? '').replaceAll(RegExp(r'\s+t="[^"]*"'), '');
      return '<c r="$addr"$attrs t="inlineStr"><is><t xml:space="preserve">${_esc(v)}</t></is></c>';
    });
  }
}

String _read(Archive a, String name) {
  final f = a.findFile(name);
  if (f == null) {
    throw Exception('The template is missing $name');
  }
  return utf8.decode(f.content as List<int>);
}

/// Fills the DATE_AND_TAIL template with everything entered for one jet.
Future<Uint8List> buildWorkbook(Jet jet) async {
  final data = await rootBundle.load('assets/template.xlsx');
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final arc = ZipDecoder().decodeBytes(bytes);
  final sheetRe = RegExp(r'^xl/worksheets/sheet(\d+)\.xml$');

  final f = _Filler();
  for (final file in arc.files) {
    if (!file.isFile) {
      continue;
    }
    final m = sheetRe.firstMatch(file.name);
    if (m != null) {
      f.sheets[int.parse(m.group(1)!)] = utf8.decode(file.content as List<int>);
    }
  }

  // ---- Servicings: one PPOS sheet each ----
  final servicings = jet.servicings.take(kMaxServicings).toList();
  for (var i = 0; i < servicings.length; i++) {
    _fillServicing(f, i + 1, jet, servicings[i]);
  }

  // ---- Jobs ----
  final flc = jet.jobs.where((e) => !e.isMisc).toList();
  final misc = jet.jobs.where((e) => e.isMisc).toList();
  final maxSlots = kMaxPerJobSheet * kMaxJobSheets;
  var jobSheets = 0;
  if (flc.isNotEmpty || misc.isNotEmpty) {
    final a = (flc.length + kMaxPerJobSheet - 1) ~/ kMaxPerJobSheet;
    final b = (misc.length + kMaxPerJobSheet - 1) ~/ kMaxPerJobSheet;
    jobSheets = (a > b ? a : b).clamp(1, kMaxJobSheets).toInt();
  }
  for (var s = 1; s <= jobSheets; s++) {
    f.put(8 + s, 'C2', jet.tail);
    f.put(8 + s, 'G2', jet.date);
  }
  for (var i = 0; i < flc.length && i < maxSlots; i++) {
    final n = 8 + i ~/ kMaxPerJobSheet + 1;
    final k = i % kMaxPerJobSheet;
    final e = flc[i];
    final t = Templates.find(e.tplId);
    if (t != null) {
      f.put(n, 'C${8 + 20 * k}', t.render(e.values, sideChoice: e.side));
    }
    f.put(n, 'B${9 + 20 * k}', e.open);
    f.put(n, 'B${10 + 20 * k}', e.close);
  }
  for (var i = 0; i < misc.length && i < maxSlots; i++) {
    final n = 8 + i ~/ kMaxPerJobSheet + 1;
    final k = i % kMaxPerJobSheet;
    final e = misc[i];
    final t = Templates.find(e.tplId);
    if (t != null) {
      f.put(n, 'K${8 + 20 * k}', t.render(e.values));
    }
    f.put(n, 'J${9 + 20 * k}', e.open);
    f.put(n, 'J${10 + 20 * k}', e.close);
  }

  // ---- Work out which sheets to drop (the ones nobody used) ----
  var keepPpos = servicings.length;
  if (keepPpos == 0 && jobSheets == 0) {
    keepPpos = 1; // never produce an empty workbook
  }
  final remove = <int>{};
  for (var n = 1; n <= kMaxServicings; n++) {
    if (n > keepPpos) {
      remove.add(n);
    }
  }
  for (var m = 1; m <= kMaxJobSheets; m++) {
    if (m > jobSheets) {
      remove.add(8 + m);
    }
  }

  var wbx = _read(arc, 'xl/workbook.xml');
  var rels = _read(arc, 'xl/_rels/workbook.xml.rels');
  var types = _read(arc, '[Content_Types].xml');
  for (final n in remove) {
    final name = n <= 8 ? 'PPOS $n' : 'JOBS ${n - 8}';
    wbx = wbx.replaceAll(RegExp('<sheet [^>]*name="$name"[^>]*/>'), '');
    rels = rels.replaceAll(RegExp('<Relationship [^>]*Target="/xl/worksheets/sheet$n\\.xml"[^>]*/>'), '');
    types = types.replaceAll(RegExp('<Override PartName="/xl/worksheets/sheet$n\\.xml"[^>]*/>'), '');
  }

  // ---- Write the new .xlsx ----
  final out = Archive();
  for (final file in arc.files) {
    if (!file.isFile) {
      continue;
    }
    final m = sheetRe.firstMatch(file.name);
    List<int> content;
    if (m != null) {
      final n = int.parse(m.group(1)!);
      if (remove.contains(n)) {
        continue;
      }
      content = utf8.encode(f.sheets[n] ?? '');
    } else if (file.name == 'xl/workbook.xml') {
      content = utf8.encode(wbx);
    } else if (file.name == 'xl/_rels/workbook.xml.rels') {
      content = utf8.encode(rels);
    } else if (file.name == '[Content_Types].xml') {
      content = utf8.encode(types);
    } else {
      content = file.content as List<int>;
    }
    out.addFile(ArchiveFile(file.name, content.length, content));
  }
  final encoded = ZipEncoder().encode(out);
  if (encoded == null) {
    throw Exception('Could not create the Excel file.');
  }
  return Uint8List.fromList(encoded);
}

void _fillServicing(_Filler f, int n, Jet jet, Servicing v) {
  f.put(n, 'B2', v.isOthers ? 'OTHERS' : v.type);
  if (v.isOthers) {
    f.put(n, 'B3', v.specify);
  }
  f.put(n, 'G2', jet.date);
  f.put(n, 'G4', jet.tail);
  f.put(n, 'C5', v.doneBy);
  f.put(n, 'C6', v.start);
  f.put(n, 'C7', v.fff);
  f.put(n, 'C8', v.fffEnd);

  const fuelCols = ['B', 'C', 'D', 'E', 'F'];
  for (var i = 0; i < 5; i++) {
    f.put(n, '${fuelCols[i]}13', v.fuelSvc[i]);
    f.put(n, '${fuelCols[i]}14', v.fuelTot[i]);
  }
  const oilCols = ['B', 'C', 'D', 'E', 'F', 'G'];
  for (var i = 0; i < 6; i++) {
    f.put(n, '${oilCols[i]}17', v.oilSvc[i]);
    f.put(n, '${oilCols[i]}18', v.oilTot[i]);
  }
  const hrCols = ['C', 'D', 'E', 'F', 'G'];
  for (var i = 0; i < 5; i++) {
    f.put(n, '${hrCols[i]}24', v.hrsTot[i]);
    f.put(n, '${hrCols[i]}25', v.hrsDiff[i]);
  }

  for (var k = 0; k < v.ops.length && k < 10; k++) {
    final op = v.ops[k];
    final t = Templates.find(op.tplId);
    if (t != null) {
      f.put(n, 'C${33 + 6 * k}', t.render(op.values));
    }
    f.put(n, 'B${34 + 6 * k}', op.open);
    f.put(n, 'B${35 + 6 * k}', op.close);
  }
}
