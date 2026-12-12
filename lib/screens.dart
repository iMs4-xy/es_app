import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'export.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

Future<bool> confirmDelete(BuildContext context, String what) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Delete $what?'),
      content: const Text('This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
      ],
    ),
  );
  return r ?? false;
}

const TextStyle _bodyStyle = TextStyle(fontFamily: kBody, fontSize: 17, color: Color(0xFF33413B), height: 1.35);
const TextStyle _condStyle = TextStyle(fontFamily: kCond, fontWeight: FontWeight.w700, fontSize: 19, letterSpacing: 0.8, color: kInk);

// ---------------------------------------------------------------- first launch

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  String rank = '';
  String name = '';

  Future<void> _go() async {
    await Store.instance.saveProfile(rank, name);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Welcome',
      sub: 'First time only',
      children: [
        const Text('Tell the app who you are once. It fills this into every form for you, and you can change it later in Settings.',
            style: _bodyStyle),
        ColorField(label: 'Rank', value: rank, onChanged: (v) => rank = v),
        ColorField(label: 'Name', value: name, onChanged: (v) => name = v),
        BigButton(text: 'Save and continue', kind: 1, onTap: _go),
      ],
    );
  }
}

// ---------------------------------------------------------------- settings

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String rank = Store.instance.rank;
  String name = Store.instance.name;

  Future<void> _save() async {
    await Store.instance.saveProfile(rank, name);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Settings',
      sub: 'Saved on this device',
      onBack: () => Navigator.of(context).pop(),
      children: [
        ColorField(label: 'Rank', value: rank, onChanged: (v) => rank = v),
        ColorField(label: 'Name', value: name, onChanged: (v) => name = v),
        BigButton(text: 'Save', kind: 1, onTap: _save),
      ],
    );
  }
}

// ---------------------------------------------------------------- home

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _open(Jet j) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => JetScreen(jet: j)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.instance;
    return PageShell(
      title: 'FLC ES',
      sub: 'Flight line crew chief',
      tall: true,
      children: [
        Text(s.who.isEmpty ? 'Welcome.' : 'Welcome back, ${s.who}.', style: _bodyStyle),
        SizedBox(
          height: 100,
          child: ElevatedButton(
            onPressed: () => _open(s.newJet()),
            style: ElevatedButton.styleFrom(
              backgroundColor: kBlue,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text('+  CREATE ES',
                style: TextStyle(fontFamily: kCond, fontWeight: FontWeight.w700, fontSize: 32, letterSpacing: 2.5)),
          ),
        ),
        if (s.jets.isNotEmpty) const SectionLabel('In progress'),
        for (final j in s.jets)
          EntryCard(
            key: ObjectKey(j),
            chip: 'Jet',
            chipColor: kNavy,
            text:
                '${j.tail.trim().isEmpty ? 'No tail yet' : j.tail.trim()}  ·  ${j.date}  ·  ${j.servicings.length + j.jobs.length} entries',
            onTap: () => _open(j),
            onDelete: () async {
              if (!await confirmDelete(context, 'this jet file')) return;
              await Store.instance.deleteJet(j);
              if (mounted) setState(() {});
            },
          ),
        BigButton(
          text: 'Settings',
          kind: 2,
          onTap: () async {
            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            if (mounted) setState(() {});
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- one jet's file

class JetScreen extends StatefulWidget {
  final Jet jet;
  const JetScreen({super.key, required this.jet});
  @override
  State<JetScreen> createState() => _JetScreenState();
}

class _JetScreenState extends State<JetScreen> {
  Jet get jet => widget.jet;

  void _changed() {
    setState(() {});
    Store.instance.persist();
  }

  Future<void> _addServicing() async {
    if (jet.servicings.length >= kMaxServicings) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The template holds up to 8 servicings per jet.')));
      return;
    }
    final s = Servicing(doneBy: Store.instance.who);
    jet.servicings.add(s);
    Store.instance.persist();
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ServicingScreen(servicing: s)));
    if (mounted) setState(() {});
  }

  Future<void> _addJob() async {
    final j = JobEntry();
    jet.jobs.add(j);
    Store.instance.persist();
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => JobScreen(job: j)));
    if (mounted) setState(() {});
  }

  Future<void> _finish() async {
    try {
      final bytes = await buildWorkbook(jet);
      final name = jet.fileName;
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Save ES file',
        fileName: name,
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (uri == null) return;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved $name')));
    } catch (e, st) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Could not save the file'),
          content: SingleChildScrollView(child: Text('$e\n\n$st')),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
    }
  }

  String _jobText(JobEntry e) {
    final t = Templates.find(e.tplId);
    if (t == null) return 'New job';
    if (t.side) return e.side.isEmpty ? 'MAIN TIRE CHANGE' : '${e.side} TIRE CHANGE';
    return t.title;
  }

  @override
  Widget build(BuildContext context) {
    final empty = jet.servicings.isEmpty && jet.jobs.isEmpty;
    return PageShell(
      title: jet.tail.trim().isEmpty ? 'New jet' : 'Jet ${jet.tail.trim()}',
      sub: 'Today\u2019s file',
      onBack: () => Navigator.of(context).pop(),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: ColorField(
                    label: 'Tail', value: jet.tail, onChanged: (v) {
              jet.tail = v;
              _changed();
            })),
            const SizedBox(width: 10),
            Expanded(
                child: ColorField(
                    label: 'Date (DDMMYY)', value: jet.date, kind: FieldKind.date, onChanged: (v) {
              jet.date = v;
              _changed();
            })),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('FILE NAME',
                  style: TextStyle(fontFamily: kBody, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 1.4, color: Colors.white)),
              const SizedBox(height: 4),
              Text(jet.fileName,
                  style: const TextStyle(fontFamily: kCond, fontWeight: FontWeight.w700, fontSize: 21, letterSpacing: 0.8, color: Colors.white)),
            ],
          ),
        ),
        const SectionLabel('Entries'),
        if (empty) const Text('Nothing added yet. Add a servicing or a job below.', style: _bodyStyle),
        for (final s in jet.servicings)
          EntryCard(
            key: ObjectKey(s),
            chip: 'Servicing',
            text: s.type.isEmpty ? 'New servicing' : s.shortName,
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ServicingScreen(servicing: s)));
              if (mounted) setState(() {});
            },
            onDelete: () async {
              if (!await confirmDelete(context, 'this servicing')) return;
              jet.servicings.remove(s);
              _changed();
            },
          ),
        for (final e in jet.jobs)
          EntryCard(
            key: ObjectKey(e),
            chip: e.isMisc ? 'Misc' : 'Job',
            chipColor: kNavy,
            text: _jobText(e),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => JobScreen(job: e)));
              if (mounted) setState(() {});
            },
            onDelete: () async {
              if (!await confirmDelete(context, 'this job')) return;
              jet.jobs.remove(e);
              _changed();
            },
          ),
        BigButton(text: 'Add servicing', kind: 2, onTap: _addServicing),
        BigButton(text: 'Add job', kind: 2, onTap: _addJob),
        BigButton(text: 'Finish and save', kind: 1, onTap: _finish),
      ],
    );
  }
}

// ---------------------------------------------------------------- servicing form

class ServicingScreen extends StatefulWidget {
  final Servicing servicing;
  const ServicingScreen({super.key, required this.servicing});
  @override
  State<ServicingScreen> createState() => _ServicingScreenState();
}

class _ServicingScreenState extends State<ServicingScreen> {
  Servicing get s => widget.servicing;

  void _p() => Store.instance.persist();

  Widget _pair(String title, List<String> a, List<String> b, int i,
      {String l1 = 'SVC', String l2 = 'TOTAL'}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: _condStyle),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: ColorField(label: l1, kind: FieldKind.number, value: a[i], onChanged: (v) {
              a[i] = v;
              _p();
            })),
            const SizedBox(width: 10),
            Expanded(
                child: ColorField(label: l2, kind: FieldKind.number, value: b[i], onChanged: (v) {
              b[i] = v;
              _p();
            })),
          ],
        ),
      ],
    );
  }

  Widget _opCard(OpEntry op, int n) {
    final t = Templates.find(op.tplId);
    final fields = <Widget>[];
    if (t != null) {
      for (var i = 0; i < t.labels.length; i++) {
        fields.add(const SizedBox(height: 12));
        fields.add(ColorField(
          key: ValueKey('${op.hashCode}-${t.id}-$i'),
          label: t.labels[i],
          value: i < op.values.length ? op.values[i] : '',
          onChanged: (v) {
            while (op.values.length <= i) {
              op.values.add('');
            }
            op.values[i] = v;
            _p();
          },
        ));
      }
    }
    return Container(
      key: ObjectKey(op),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('SERVICING ${n + 1}', style: _condStyle)),
              IconButton(
                onPressed: () {
                  setState(() => s.ops.remove(op));
                  _p();
                },
                icon: const Icon(Icons.delete_outline, color: Color(0xFF8A3B33)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: DropdownButtonFormField<String>(
              key: ValueKey('dd-${op.hashCode}-${op.tplId}'),
              value: t?.id,
              isExpanded: true,
              hint: const Text('Choose servicing'),
              items: Templates.ops
                  .map((x) => DropdownMenuItem<String>(
                      value: x.id, child: Text(x.title, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (id) {
                if (id == null) return;
                final nt = Templates.find(id);
                if (nt == null) return;
                setState(() {
                  op.tplId = id;
                  op.values = List<String>.generate(nt.labels.length, (_) => '');
                });
                _p();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(children: fields),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: ColorField(label: 'Open', kind: FieldKind.time, value: op.open, onChanged: (v) {
                  op.open = v;
                  _p();
                })),
                const SizedBox(width: 10),
                Expanded(
                    child: ColorField(label: 'Close', kind: FieldKind.time, value: op.close, onChanged: (v) {
                  op.close = v;
                  _p();
                })),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const fuelNames = ['INT', 'LH WT', 'RH WT', 'CL', 'CFT'];
    const oilNames = ['ENG OIL', 'NOSE', 'LH', 'RH', 'H70', 'LOX'];
    const hrNames = ['AFH', 'EFT', 'JFS', 'LANDING', 'ARREST'];
    return PageShell(
      title: 'Servicing',
      sub: 'Edit servicing',
      onBack: () => Navigator.of(context).pop(),
      children: [
        const Text('SERVICING TYPE',
            style: TextStyle(fontFamily: kBody, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 0.9, color: Color(0xFF4B5D55))),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: Templates.servicingTypes
              .map((t) => ChoiceChip(
                    label: Text(t,
                        style: TextStyle(
                            fontFamily: kBody,
                            fontWeight: FontWeight.w600,
                            color: s.type == t ? Colors.white : kInk)),
                    selected: s.type == t,
                    checkmarkColor: Colors.white,
                    selectedColor: kBlue,
                    backgroundColor: kEmpty,
                    onSelected: (_) {
                      setState(() => s.type = t);
                      _p();
                    },
                  ))
              .toList(),
        ),
        if (s.isOthers)
          ColorField(label: 'Specify', value: s.specify, onChanged: (v) {
            s.specify = v;
            _p();
          }),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: ColorField(label: 'Start time', kind: FieldKind.time, value: s.start, onChanged: (v) {
              s.start = v;
              _p();
            })),
            const SizedBox(width: 10),
            Expanded(
                child: ColorField(label: 'Done by', value: s.doneBy, onChanged: (v) {
              s.doneBy = v;
              _p();
            })),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: ColorField(label: 'FFF signed by', value: s.fff, onChanged: (v) {
              s.fff = v;
              _p();
            })),
            const SizedBox(width: 10),
            Expanded(
                child: ColorField(label: 'FFF / end time', kind: FieldKind.time, value: s.fffEnd, onChanged: (v) {
              s.fffEnd = v;
              _p();
            })),
          ],
        ),
        const SectionLabel('Fuel'),
        for (var i = 0; i < 5; i++) _pair(fuelNames[i], s.fuelSvc, s.fuelTot, i),
        const SectionLabel('Oil / misc'),
        for (var i = 0; i < 6; i++) _pair(oilNames[i], s.oilSvc, s.oilTot, i),
        const SectionLabel('Hours and landings'),
        for (var i = 0; i < 5; i++) _pair(hrNames[i], s.hrsTot, s.hrsDiff, i, l1: 'TOTAL', l2: 'DIFFERENCE'),
        const SectionLabel('Servicings (up to 10)'),
        for (var i = 0; i < s.ops.length; i++) _opCard(s.ops[i], i),
        BigButton(
          text: 'Add servicings',
          kind: 2,
          onTap: s.ops.length >= 10
              ? null
              : () {
                  setState(() => s.ops.add(OpEntry()));
                  _p();
                },
        ),
        BigButton(text: 'Save servicing', kind: 1, onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}

// ---------------------------------------------------------------- job form

class JobScreen extends StatefulWidget {
  final JobEntry job;
  const JobScreen({super.key, required this.job});
  @override
  State<JobScreen> createState() => _JobScreenState();
}

class _JobScreenState extends State<JobScreen> {
  JobEntry get job => widget.job;

  void _p() => Store.instance.persist();

  @override
  Widget build(BuildContext context) {
    final t = Templates.find(job.tplId);
    final fields = <Widget>[];
    if (t != null) {
      for (var i = 0; i < t.labels.length; i++) {
        fields.add(ColorField(
          key: ValueKey('${job.hashCode}-${t.id}-$i'),
          label: t.labels[i],
          value: i < job.values.length ? job.values[i] : '',
          onChanged: (v) {
            while (job.values.length <= i) {
              job.values.add('');
            }
            job.values[i] = v;
            _p();
          },
        ));
      }
    }
    final items = <DropdownMenuItem<String>>[
      ...Templates.jobs.map((x) => DropdownMenuItem<String>(
          value: x.id, child: Text(x.title, overflow: TextOverflow.ellipsis))),
      ...Templates.misc.map((x) => DropdownMenuItem<String>(
          value: x.id, child: Text('MISC: ${x.title}', overflow: TextOverflow.ellipsis))),
    ];
    return PageShell(
      title: 'Job',
      sub: 'Edit job',
      onBack: () => Navigator.of(context).pop(),
      children: [
        const Text('JOB',
            style: TextStyle(fontFamily: kBody, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 0.9, color: Color(0xFF4B5D55))),
        DropdownButtonFormField<String>(
          key: ValueKey('jd-${job.hashCode}-${job.tplId}'),
          value: t?.id,
          isExpanded: true,
          hint: const Text('Choose a job'),
          items: items,
          onChanged: (id) {
            if (id == null) return;
            final nt = Templates.find(id);
            if (nt == null) return;
            setState(() {
              job.tplId = id;
              job.side = '';
              job.values = List<String>.generate(nt.labels.length, (_) => '');
            });
            _p();
          },
        ),
        if (t != null && t.side)
          Wrap(
            spacing: 8,
            children: ['LH', 'RH']
                .map((x) => ChoiceChip(
                      label: Text(x,
                          style: TextStyle(
                              fontFamily: kBody,
                              fontWeight: FontWeight.w700,
                              color: job.side == x ? Colors.white : kInk)),
                      selected: job.side == x,
                      checkmarkColor: Colors.white,
                      selectedColor: kBlue,
                      backgroundColor: kEmpty,
                      onSelected: (_) {
                        setState(() => job.side = x);
                        _p();
                      },
                    ))
                .toList(),
          ),
        ...fields,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: ColorField(label: 'Open', kind: FieldKind.time, value: job.open, onChanged: (v) {
              job.open = v;
              _p();
            })),
            const SizedBox(width: 10),
            Expanded(
                child: ColorField(label: 'Close', kind: FieldKind.time, value: job.close, onChanged: (v) {
              job.close = v;
              _p();
            })),
          ],
        ),
        BigButton(text: 'Save job', kind: 1, onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}
