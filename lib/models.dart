import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

List<String> _list(dynamic v, int n) {
  final out = <String>[];
  if (v is List) {
    for (final e in v) {
      out.add(e.toString());
    }
  }
  while (out.length < n) {
    out.add('');
  }
  return out;
}

/// One pre-written wording from the template's appendix (an operation, a job or a misc entry).
class Tpl {
  final String id;
  final String title;
  final String short;
  final bool side;
  final List<String> segs;
  final List<String> labels;

  Tpl({
    required this.id,
    required this.title,
    required this.short,
    required this.side,
    required this.segs,
    required this.labels,
  });

  factory Tpl.fromJson(Map<String, dynamic> j) => Tpl(
        id: j['id'] as String,
        title: j['title'] as String,
        short: (j['short'] ?? '') as String,
        side: (j['side'] ?? false) as bool,
        segs: List<String>.from(j['segs'] as List),
        labels: List<String>.from(j['labels'] as List),
      );

  /// Builds the text that goes into the Excel cell: the fixed wording with
  /// each typed value placed after its label.
  String render(List<String> values, {String sideChoice = ''}) {
    final b = StringBuffer();
    for (var i = 0; i < segs.length; i++) {
      b.write(segs[i]);
      if (i < labels.length) {
        final v = i < values.length ? values[i].trim() : '';
        if (v.isNotEmpty) {
          b.write(' $v');
        }
      }
    }
    var t = b.toString().trimLeft();
    if (sideChoice.isNotEmpty) {
      t = t.replaceAll('LH/RH', sideChoice);
    }
    return t;
  }
}

class Templates {
  static List<String> servicingTypes = [];
  static List<Tpl> ops = [];
  static List<Tpl> jobs = [];
  static List<Tpl> misc = [];

  static final Tpl otherOp = Tpl(
    id: 'opOther',
    title: 'OTHER (TYPE YOUR OWN WORDING)',
    short: '',
    side: false,
    segs: ['', ''],
    labels: ['Description'],
  );

  static Future<void> load() async {
    final raw = await rootBundle.loadString('assets/templates.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    servicingTypes = List<String>.from(j['servicingTypes'] as List);
    ops = (j['ops'] as List)
        .map((e) => Tpl.fromJson(e as Map<String, dynamic>))
        .toList();
    ops.add(otherOp);
    jobs = (j['jobs'] as List)
        .map((e) => Tpl.fromJson(e as Map<String, dynamic>))
        .toList();
    misc = (j['misc'] as List)
        .map((e) => Tpl.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Tpl? find(String id) {
    for (final t in [...ops, ...jobs, ...misc]) {
      if (t.id == id) {
        return t;
      }
    }
    return null;
  }
}

class OpEntry {
  String tplId;
  List<String> values;
  String open;
  String close;

  OpEntry({this.tplId = '', List<String>? values, this.open = '', this.close = ''})
      : values = values ?? [];

  Map<String, dynamic> toJson() => {'t': tplId, 'v': values, 'o': open, 'c': close};

  factory OpEntry.fromJson(Map<String, dynamic> j) => OpEntry(
        tplId: (j['t'] ?? '') as String,
        values: _list(j['v'], 0),
        open: (j['o'] ?? '') as String,
        close: (j['c'] ?? '') as String,
      );
}

class JobEntry {
  String tplId;
  List<String> values;
  String open;
  String close;
  String side;

  JobEntry({this.tplId = '', List<String>? values, this.open = '', this.close = '', this.side = ''})
      : values = values ?? [];

  bool get isMisc => tplId.startsWith('misc');

  Map<String, dynamic> toJson() =>
      {'t': tplId, 'v': values, 'o': open, 'c': close, 's': side};

  factory JobEntry.fromJson(Map<String, dynamic> j) => JobEntry(
        tplId: (j['t'] ?? '') as String,
        values: _list(j['v'], 0),
        open: (j['o'] ?? '') as String,
        close: (j['c'] ?? '') as String,
        side: (j['s'] ?? '') as String,
      );
}

class Servicing {
  String type;
  String specify;
  String start;
  String doneBy;
  String fff;
  String fffEnd;
  List<String> fuelSvc;
  List<String> fuelTot;
  List<String> oilSvc;
  List<String> oilTot;
  List<String> hrsTot;
  List<String> hrsDiff;
  List<OpEntry> ops;

  Servicing({
    this.type = '',
    this.specify = '',
    this.start = '',
    this.doneBy = '',
    this.fff = '',
    this.fffEnd = '',
  })  : fuelSvc = List.filled(5, ''),
        fuelTot = List.filled(5, ''),
        oilSvc = List.filled(6, ''),
        oilTot = List.filled(6, ''),
        hrsTot = List.filled(5, ''),
        hrsDiff = List.filled(5, ''),
        ops = [] {
    oilTot[4] = '100'; // H70 total is normally 100
  }

  bool get isOthers => type.toUpperCase().startsWith('OTHERS');

  /// Short name used in the file name.
  String get shortName {
    if (isOthers) {
      return specify.trim().isNotEmpty ? specify.trim() : 'OTHERS';
    }
    return type.trim();
  }

  Map<String, dynamic> toJson() => {
        'type': type,
        'specify': specify,
        'start': start,
        'doneBy': doneBy,
        'fff': fff,
        'fffEnd': fffEnd,
        'fuelSvc': fuelSvc,
        'fuelTot': fuelTot,
        'oilSvc': oilSvc,
        'oilTot': oilTot,
        'hrsTot': hrsTot,
        'hrsDiff': hrsDiff,
        'ops': ops.map((e) => e.toJson()).toList(),
      };

  factory Servicing.fromJson(Map<String, dynamic> j) {
    final s = Servicing(
      type: (j['type'] ?? '') as String,
      specify: (j['specify'] ?? '') as String,
      start: (j['start'] ?? '') as String,
      doneBy: (j['doneBy'] ?? '') as String,
      fff: (j['fff'] ?? '') as String,
      fffEnd: (j['fffEnd'] ?? '') as String,
    );
    s.fuelSvc = _list(j['fuelSvc'], 5);
    s.fuelTot = _list(j['fuelTot'], 5);
    s.oilSvc = _list(j['oilSvc'], 6);
    s.oilTot = _list(j['oilTot'], 6);
    s.hrsTot = _list(j['hrsTot'], 5);
    s.hrsDiff = _list(j['hrsDiff'], 5);
    s.ops = ((j['ops'] ?? []) as List)
        .map((e) => OpEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return s;
  }
}

class Jet {
  String id;
  String tail;
  String date;
  List<Servicing> servicings;
  List<JobEntry> jobs;

  Jet({required this.id, this.tail = '', this.date = ''})
      : servicings = [],
        jobs = [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'tail': tail,
        'date': date,
        'servicings': servicings.map((e) => e.toJson()).toList(),
        'jobs': jobs.map((e) => e.toJson()).toList(),
      };

  factory Jet.fromJson(Map<String, dynamic> j) {
    final jet = Jet(
      id: j['id'] as String,
      tail: (j['tail'] ?? '') as String,
      date: (j['date'] ?? '') as String,
    );
    jet.servicings = ((j['servicings'] ?? []) as List)
        .map((e) => Servicing.fromJson(e as Map<String, dynamic>))
        .toList();
    jet.jobs = ((j['jobs'] ?? []) as List)
        .map((e) => JobEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return jet;
  }

  /// Short job names for the file name, e.g. "NOSE TIRE CHANGE".
  List<String> get jobNames {
    final out = <String>[];
    for (final e in jobs) {
      final t = Templates.find(e.tplId);
      if (t == null || t.short.isEmpty) {
        continue;
      }
      var n = t.short;
      if (t.side) {
        n = e.side.isEmpty ? 'MAIN TIRE CHANGE' : '${e.side} TIRE CHANGE';
      }
      out.add(n);
    }
    return out;
  }

  /// File name in the form "221225 - 696 BF, NOSE TIRE CHANGE.xlsx".
  String get fileName {
    final parts = <String>[];
    for (final s in servicings) {
      final n = s.shortName;
      if (n.isNotEmpty && !parts.contains(n)) {
        parts.add(n);
      }
    }
    for (final n in jobNames) {
      if (!parts.contains(n)) {
        parts.add(n);
      }
    }
    final head = [date.trim(), tail.trim()].where((e) => e.isNotEmpty).join(' - ');
    var name = head;
    if (parts.isNotEmpty) {
      name = name.isEmpty ? parts.join(', ') : '$name ${parts.join(', ')}';
    }
    if (name.isEmpty) {
      name = 'ES';
    }
    name = name.replaceAll('/', '-').replaceAll(RegExp(r'[\\:*?"<>|]'), '');
    return '$name.xlsx';
  }
}
