/// Short questions that come up from the bottom of the screen.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../bridge.dart';
import '../coach.dart' as c;
import '../data.dart';
import '../models.dart';
import '../muscles.dart';
import '../state.dart';
import '../theme.dart';
import '../words.dart';
import 'form.dart';
import 'workout.dart';

void _pop(BuildContext c) => Navigator.of(c).pop();

InputDecoration box(BuildContext c, {String? unit, String? hint}) => InputDecoration(
  filled: true,
  fillColor: c.tone.card,
  suffixText: unit,
  floatingLabelBehavior: FloatingLabelBehavior.always, // keeps the unit in sight while the field is empty
  suffixStyle: c.soft,
  hintText: hint,
  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: accent, width: 2.5)),
);

void askPeople(BuildContext context) => ask(context, 'Who is training?', (c) => [
  Rows([
    for (final p in app.profiles)
      RowItem(p.name, sub: goals[p.goal]!.$1, checked: p.id == app.me.id, onTap: () {
        app.use(p.id);
        _pop(c);
      }),
  ]),
  gap(14),
  Btn('Add a person', () {
    _pop(c);
    openForm(context);
  }),
]);

void askWeight(BuildContext context) => ask(context, 'Log your weight', (_) => [const _Weigh()]);

class _Weigh extends StatefulWidget {
  const _Weigh();
  @override
  State<_Weigh> createState() => _WeighState();
}

class _WeighState extends State<_Weigh> {
  final _text = TextEditingController(text: kg(app.me.weight));
  String? _err;
  void _save() {
    final v = double.tryParse(_text.text.trim().replaceAll(',', '.'));
    if (v == null || v < 30 || v > 300) return setState(() => _err = 'Enter a weight from 30 to 300 kg.');
    app.logWeight(v);
    toast(context, 'Weight saved');
    _pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Best in the morning, once a week. Small ups and downs are water.', style: context.soft),
      gap(14),
      Semantics(
        label: 'Weight in kilograms',
        child: TextField(
          controller: _text,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: context.body.copyWith(fontSize: 20),
          decoration: box(context, unit: 'kg'),
          onSubmitted: (_) => _save(),
        ),
      ),
      if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: context.body.copyWith(color: context.tone.bad))),
      gap(12),
      Btn('Save weight', _save),
      if (app.weights.isNotEmpty) ...[
        gap(14),
        Rows([
          for (final w in app.weights.reversed.take(4))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(shortDate(w.date), style: context.body))),
                  Text('${kg(w.kg)} kg', style: context.h3),
                  if (app.weights.length > 1)
                    Press(label: 'Delete ${shortDate(w.date)}', onTap: () => setState(() => app.deleteDoc(w.key)), child: Padding(padding: const EdgeInsets.all(12), child: Icon(Icons.delete_outline_rounded, color: context.tone.soft))),
                ],
              ),
            ),
        ]),
      ],
    ],
  );
}

void askFeeling(BuildContext context) {
  if (app.training) {
    openWorkout(context);
    return;
  }
  final type = app.typeForToday;
  void begin(BuildContext c, String feel) {
    Bridge.wake();
    _pop(c);
    app.start(feel, type);
    openWorkout(context);
  }

  ask(context, 'How do you feel today?', (c) => [
    for (final (k, t, s) in const [('good', 'Good', 'The workout as planned'), ('tired', 'Tired', 'One set fewer, same weights'), ('sore', 'Still sore', 'One set fewer, no increases')])
      Padding(padding: const EdgeInsets.only(bottom: 10), child: Choice(t, false, () => begin(c, k), sub: s, wide: true)),
    Choice('Ill or feverish', false, () {
      _pop(c);
      ask(context, 'Rest today', (c) => [
        Text('With a fever or symptoms in your chest or stomach, training makes it worse. Your plan waits for you and starts lighter if you are away for more than 10 days.', style: c.body),
        gap(18),
        Btn('OK', () => _pop(c)),
      ]);
    }, sub: 'Not today', wide: true),
  ]);
}

/// Whether an exercise is in the workouts of this week.
bool planned(String id) => c.week(app.me, app.sessions, app.today).days.any((d) => d.type != null && c.workout(app.me, app.sessions, d.type!, null, app.today).items.any((i) => i.id == id)) || plannedIds().contains(id);

/// Every exercise in the next two weeks of the plan, in order.
Set<String> plannedIds() {
  final weeks = c.program(app.me, app.sessions, app.today), now = weeks.indexWhere((w) => w.now);
  return {for (final w in weeks.skip(math.max(0, now)).take(2)) for (final k in w.workouts) for (final i in k.items) i.id};
}

void _swapped(BuildContext context, BuildContext sheet, String base, String? to) {
  app.swap(base, to == base ? null : to);
  toast(context, to == null || to == base ? 'Original exercise is back' : 'Swapped for ${nameOf(to).toLowerCase()}');
  _pop(sheet);
}

void askSwap(BuildContext context, String id) {
  final base = c.baseOf(app.me, id), now = app.me.swaps[base];
  ask(context, 'Swap ${nameOf(id).toLowerCase()}', (cx) => [
    Text('The new exercise takes its place in every workout.', style: cx.soft),
    gap(14),
    if (c.swapsFor(app.me, base).isEmpty) Text('No other exercise fits your profile.', style: cx.body),
    for (final a in c.swapsFor(app.me, base)) Padding(padding: const EdgeInsets.only(bottom: 10), child: Choice(nameOf(a), now == a, () => _swapped(context, cx, base, a), sub: exercises[a]!['works'], wide: true)),
    if (now != null) ...[Btn('Use ${nameOf(base).toLowerCase()} again', () => _swapped(context, cx, base, null), kind: Kind.line), gap(10)],
    Btn('Cancel', () => _pop(cx), kind: Kind.line),
  ]);
}

/// Puts an exercise that is not in the plan in the place of one that is.
void askUse(BuildContext context, String id) {
  final p = app.me, mine = {for (final (m, l) in workOf(id)) if (l == 3) m};
  int same(String x) => workOf(x).where((m) => m.$2 == 3 && mine.contains(m.$1)).length;
  final all = plannedIds().toList(), at = {for (final (i, x) in all.indexed) x: i};
  all.sort((a, b) => same(b) != same(a) ? same(b) - same(a) : at[a]! - at[b]!);
  final no = !c.allowed(p, id)
      ? 'Your profile says this could hurt a sore spot, so the plan leaves it out. You can still look at it.'
      : !hasGear(p.gear, id)
      ? 'Your plan is made for ${gears[p.gear]!.toLowerCase()}. Change that in your profile to use this one.'
      : null;
  ask(context, no == null ? 'What should it replace?' : 'Not in this plan', (cx) => [
    if (no != null) ...[Text(no, style: cx.body), gap(18)] else ...[
      Text('Exercises for the same muscles come first.', style: cx.soft),
      gap(14),
      for (final a in all.take(8))
        Padding(padding: const EdgeInsets.only(bottom: 10), child: Choice(nameOf(a), false, () => _swapped(context, cx, c.baseOf(app.me, a), id), sub: same(a) > 0 ? 'Works the same muscles' : exercises[a]!['works'], wide: true)),
    ],
    Btn(no == null ? 'Cancel' : 'OK', () => _pop(cx), kind: Kind.line),
  ]);
}

void askInstall(BuildContext context) => ask(context, 'Add to home screen', (c) {
  final steps = Bridge.ios
      ? const [('Tap the Share button', 'The square with an arrow pointing up. If you do not see it, tap the three dots next to the address first.'), ('Tap Add to Home Screen', 'Scroll down in the list. You may have to tap View More.'), ('Tap Add', 'Then open First Rep from its new icon.')]
      : const [('Open the browser menu', 'The three dots or lines next to the address.'), ('Tap Add to home screen', 'It can also be called Install app.'), ('Confirm', 'Then open First Rep from its new icon.')];
  return [
    if (Bridge.ready) ...[
      Text('First Rep gets its own icon, opens full screen and works without internet.', style: c.soft),
      gap(16),
      Btn('Install', () {
        Bridge.install();
        _pop(c);
      }),
    ] else
      NumberedSteps(steps),
    if (Bridge.ios && app.hasProfile) ...[
      gap(8),
      Note(title: 'Take your plan with you', body: 'On iPhone and iPad the home screen app starts empty. Copy a backup now, then choose "I have a backup" in the new app.', link: 'Copy backup text', onLink: () => copyBackup(context)),
    ],
    gap(10),
    Btn('Close', () => _pop(c), kind: Kind.line),
  ];
});

class NumberedSteps extends StatelessWidget {
  const NumberedSteps(this.steps, {super.key, this.on});
  final List<(String, String)> steps;
  final int? on;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, s) in steps.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: on == null || on == i ? accent : context.tone.line),
                child: Text('${i + 1}', style: TextStyle(fontFamily: 'Archivo Wide', fontSize: 15, color: on == null || on == i ? onAccent : context.tone.ink)),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.only(top: 5), child: Text(s.$1, style: context.h3)), gap(3), Text(s.$2, style: context.small.copyWith(fontSize: 15.5))])),
            ],
          ),
        ),
    ],
  );
}

Future<void> copyBackup(BuildContext context) async {
  final say = ScaffoldMessenger.of(context);
  try {
    await Clipboard.setData(ClipboardData(text: app.store.exportText()));
    if (context.mounted) toast(context, 'Backup copied. Paste it into Notes or a mail to yourself.');
  } catch (_) {
    say.showSnackBar(const SnackBar(content: Text('Copying was blocked. Try Save as a file.')));
  }
}

void askBackup(BuildContext context) => ask(context, 'Backup', (c) => [
  Text('Your data is on this phone only. A backup lets you move it to another phone or to a new address of this app.', style: c.soft),
  gap(16),
  Btn('Copy backup text', () {
    copyBackup(context);
    _pop(c);
  }),
  gap(10),
  Btn('Save as a file', () => Bridge.save('first-rep-backup-${app.today}.json', app.store.exportText()), kind: Kind.line),
  gap(10),
  Btn('Restore a backup', () {
    _pop(c);
    askRestore(context);
  }, kind: Kind.line),
]);

void askRestore(BuildContext context) => ask(context, 'Restore a backup', (_) => [const _Restore()]);

class _Restore extends StatefulWidget {
  const _Restore();
  @override
  State<_Restore> createState() => _RestoreState();
}

class _RestoreState extends State<_Restore> {
  final _text = TextEditingController();
  bool _bad = false;
  void _go(String t) {
    try {
      if (app.store.importText(t.trim()) == 0) throw const FormatException();
      app.load();
      toast(context, 'Backup restored');
      _pop(context);
    } catch (_) {
      setState(() => _bad = true);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Paste the backup text or pick the file.', style: context.soft),
      gap(14),
      Semantics(label: 'Backup text', child: TextField(controller: _text, minLines: 3, maxLines: 5, style: context.body, decoration: box(context))),
      if (_bad) Padding(padding: const EdgeInsets.only(top: 8), child: Text('That is not a First Rep backup. Copy the whole text and try again.', style: context.body.copyWith(color: context.tone.bad))),
      gap(12),
      Btn('Restore', () => _go(_text.text)),
      gap(10),
      Btn('Pick a file', () async {
        final t = await Bridge.pick();
        if (t != null && mounted) _go(t);
      }, kind: Kind.line),
    ],
  );
}

void askDelete(BuildContext context, {required String title, required String body, required String yes, required VoidCallback onYes}) => ask(context, title, (c) => [
  Text(body, style: c.soft),
  gap(18),
  Btn(yes, () {
    _pop(c);
    onYes();
  }, kind: Kind.danger),
  gap(10),
  Btn('Keep it', () => _pop(c), kind: Kind.line),
]);
