/// Pages that open on top of the tabs.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../bridge.dart';
import '../coach.dart' as c;
import '../data.dart';
import '../guides.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../three/barbell.dart';
import '../three/figure.dart' show Who;
import '../three/gym.dart';
import '../three/shelf.dart';
import '../three/kit.dart' show lengthenColor, shortenColor;
import '../three/stage.dart';
import '../three/view.dart';
import '../words.dart';
import 'body.dart';
import 'sheets.dart';

/// The 3D trainer that fits the profile.
Who get trainerLook => app.woman ? Who.woman : Who.man;

/// The barbell across the full width of its parent.
class Barbell extends StatelessWidget {
  const Barbell({super.key, required this.done, required this.goal, this.height = 210});
  final int done, goal;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: ShowView(() => BarbellShow(done, goal), key: ValueKey('$done/$goal'), label: '$done of $goal workouts done this week, shown as plates on a barbell'),
  );
}

/// A round button or a group of them on top of a 3D view.
class _Chip extends StatelessWidget {
  const _Chip(this.child, this.onTap, {required this.label, this.on = false});
  final Widget child;
  final VoidCallback onTap;
  final String label;
  final bool on;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: label,
    selected: on,
    sink: .9,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: on ? accent : Colors.transparent, borderRadius: BorderRadius.circular(13)),
      child: DefaultTextStyle(style: context.h3.copyWith(fontSize: 14, color: on ? onAccent : null), child: child),
    ),
  );
}

/// The controls of the trainer: muscles or body, the side you look from, closer or further away.
class StageControls extends StatefulWidget {
  const StageControls(this.show, {super.key, this.top = 6});
  final StageShow? Function() show;
  final double top;
  @override
  State<StageControls> createState() => _StageControlsState();
}

class _StageControlsState extends State<StageControls> {
  Widget _box(List<Widget> c) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: context.tone.card.withValues(alpha: .86), borderRadius: BorderRadius.circular(16)),
    child: IntrinsicWidth(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: c)),
  );

  void _look(bool muscles) {
    app.muscleLook = muscles;
    widget.show()?.muscleLook = muscles;
    setState(() {});
  }

  void _zoom(double by) => widget.show()?.zoom *= by;

  @override
  Widget build(BuildContext context) {
    final face = widget.show()?.face;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, widget.top, 12, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _box([
            _Chip(const Text('Muscles'), () => _look(true), label: 'Show the muscles', on: app.muscleLook),
            _Chip(const Text('Body'), () => _look(false), label: 'Show the body', on: !app.muscleLook),
            ]),
            gap(8),
            _box([
              _Chip(Icon(Icons.add_rounded, size: 22, color: context.tone.ink), () => _zoom(1.2), label: 'Closer'),
              _Chip(Icon(Icons.remove_rounded, size: 22, color: context.tone.ink), () => _zoom(1 / 1.2), label: 'Further away'),
            ]),
          ]),
          const Spacer(),
          Column(
            children: [
              _box([
                for (final (f, t) in const [(Face.front, 'Front'), (Face.side, 'Side'), (Face.back, 'Back')])
                  _Chip(Text(t), () {
                    // A second tap goes back to the best view.
                    setState(() => widget.show()?.face = face == f ? null : f);
                  }, label: 'See it from the ${t.toLowerCase()}', on: face == f),
              ]),
            ],
          ),
        ],
      ),
    );
  }
}

/// The trainer with a slider to go through the rep by hand.
class MoveStage extends StatefulWidget {
  const MoveStage(this.id, {super.key, this.height = 330, this.slider = true, this.controls = true, this.focus});

  /// The muscle to show alone.
  final ValueNotifier<String?>? focus;
  final String id;
  final double height;
  final bool slider, controls;
  @override
  State<MoveStage> createState() => _MoveStageState();
}

class _MoveStageState extends State<MoveStage> {
  final _phase = ValueNotifier<Phase?>(null);
  StageShow? _show;
  void _focus() => _show?.focus = widget.focus!.value;

  @override
  void initState() {
    super.initState();
    widget.focus?.addListener(_focus);
  }

  @override
  void dispose() {
    widget.focus?.removeListener(_focus);
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            Positioned.fill(
              child: ShowView(() => _show = StageShow(widget.id, who: trainerLook)
                ..muscleLook = app.muscleLook
                ..phase = _phase, key: ValueKey(widget.id), label: 'A 3D trainer showing ${exercises[widget.id]?['n'] ?? cardioMachines[widget.id]?['n']}'),
            ),
            Positioned(left: 20, bottom: 4, child: PhaseLabel(_phase)),
            if (widget.controls) Positioned.fill(bottom: null, child: StageControls(() => _show, key: ValueKey(widget.id))),
          ],
        ),
      ),
      if (widget.slider) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: RepSlider(() => _show)),
    ],
  );
}

/// Says what the working muscles do right now, in the colour of the arrow.
class PhaseLabel extends StatelessWidget {
  const PhaseLabel(this.phase, {super.key});
  final ValueNotifier<Phase?> phase;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: ValueListenableBuilder(
        valueListenable: phase,
        builder: (context, v, _) => v == null
            ? const SizedBox.shrink()
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: v == Phase.lengthen ? lengthenColor : shortenColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(switch (v) { Phase.shorten => 'Muscles contract', Phase.lengthen => 'Muscles lengthen, go slowly', Phase.hold => 'Muscles hold still' }, style: context.small.copyWith(color: context.tone.ink)),
                ],
              ),
      ),
    ),
  );
}

/// Drag to move through the rep, or let it play.
class RepSlider extends StatefulWidget {
  const RepSlider(this.show, {super.key});
  final StageShow? Function() show;
  @override
  State<RepSlider> createState() => _RepSliderState();
}

class _RepSliderState extends State<RepSlider> {
  double? _v;
  bool _slow = false;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Press(
        label: _v == null ? 'Pause' : 'Play',
        sink: .86,
        onTap: () => setState(() {
          final s = widget.show();
          _v = _v == null ? s?.at ?? 0 : null;
          s?.scrub = _v;
        }),
        child: SizedBox(width: 48, height: 48, child: Icon(_v == null ? Icons.pause_rounded : Icons.play_arrow_rounded, color: context.tone.ink, size: 28)),
      ),
      Expanded(
        child: SliderTheme(
          data: SliderThemeData(
            trackHeight: 8,
            activeTrackColor: _v == null ? context.tone.line : accent,
            inactiveTrackColor: context.tone.line,
            thumbColor: _v == null ? context.tone.ink : accent,
            overlayColor: accent.withValues(alpha: .15),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13, elevation: 0, pressedElevation: 0),
          ),
          child: Slider(
            value: _v ?? 0,
            semanticFormatterCallback: (v) => '${(v * 100).round()} percent of the rep',
            onChanged: (v) => setState(() {
              _v = v;
              widget.show()?.scrub = v;
            }),
          ),
        ),
      ),
      Press(
        label: 'Slow motion',
        checked: _slow,
        onTap: () => setState(() {
          _slow = !_slow;
          widget.show()?.speed = _slow ? .35 : 1;
          if (_v != null) widget.show()?.scrub = _v = null; // play again, so the change shows
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: _slow ? accent : context.tone.card, borderRadius: BorderRadius.circular(14)),
          child: Text('Slow', style: context.h3.copyWith(fontSize: 15, color: _slow ? onAccent : null)),
        ),
      ),
      const SizedBox(width: 16),
    ],
  );
}

class HowTo extends StatelessWidget {
  const HowTo(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final e = exercises[id]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Set up', style: context.h3),
        gap(4),
        Text(e['setup'], style: context.body),
        gap(20),
        Text('Do it', style: context.h3),
        gap(8),
        for (final (i, x) in (e['do'] as List).indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [SizedBox(width: 30, child: Text('${i + 1}', style: context.h2.copyWith(fontSize: 18))), Expanded(child: Text(x, style: context.body))],
            ),
          ),
        gap(12),
        Text('Watch out', style: context.h3),
        gap(8),
        for (final x in e['err'] as List)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [SizedBox(width: 30, child: Icon(Icons.error_outline_rounded, size: 21, color: context.tone.bad)), Expanded(child: Text(x, style: context.body))],
            ),
          ),
      ],
    );
  }
}

class ExercisePage extends StatefulWidget {
  const ExercisePage(this.id, {super.key});
  final String id;
  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  final _focus = ValueNotifier<String?>(null);
  String get id => widget.id;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final e = exercises[id]!, h = c.past(app.sessions, id).reversed.take(5).toList();
      return Sheet(
        top: MoveStage(id, focus: _focus, height: (MediaQuery.sizeOf(context).height * .4).clamp(220, 400)),
        foot: [Btn(planned(id) ? 'Swap this in my plan' : 'Use this in my plan', () => planned(id) ? askSwap(context, id) : askUse(context, id), kind: Kind.line)],
        children: [
          Semantics(header: true, child: Text(e['n'], style: context.h1)),
          gap(6),
          Text('${gears[gearOf(id)]}. German: ${e['de']}', style: context.soft),
          h2(context, 'Muscles it works'),
          MusclesWorked(id, (m) => _focus.value = m),
          h2(context, 'How to do it'),
          HowTo(id),
          gap(4),
          Align(alignment: Alignment.centerLeft, child: LinkText('Videos of this exercise', () => Bridge.open('https://www.youtube.com/results?search_query=${Uri.encodeQueryComponent('${e['n']} form')}'))),
          Text('Opens a YouTube search. The videos are not ours.', style: context.small),
          if (h.isNotEmpty) ...[
            if (e['unit'] == 'kg' && e['count'] == null) ...OneRep.of(context, id),
            h2(context, 'Your last times'),
            Rows([for (final x in h) RowItem(shortDate(x.s.date), end: x.e.sets.map((s) => setText(id, s)).join(', '))]),
          ],
        ],
      );
    },
  );
}

/// How the estimated one-rep max of an exercise moves.
abstract final class OneRep {
  static List<Widget> of(BuildContext context, String id) {
    final all = [for (final x in c.past(app.sessions, id)) if (x.e.sets.isNotEmpty) (x.s.date, c.bestOneRep(x.e))];
    if (all.isEmpty) return const [];
    final first = all.first.$2, best = all.map((x) => x.$2).reduce((a, b) => a > b ? a : b), up = first <= 0 ? 0 : ((best / first - 1) * 100).round();
    return [
      h2(context, 'Your strength'),
      Row(children: [
        Expanded(child: BigNumber('${mass(best)} $massUnit', 'estimated one-rep max')),
        const SizedBox(width: 10),
        Expanded(child: BigNumber(up > 0 ? '+$up%' : '${all.length}', up > 0 ? 'since the first time' : all.length == 1 ? 'time done' : 'times done')),
      ]),
      if (all.length > 1) ...[
        gap(12),
        LineChart([for (final (d, v) in all) (d, pounds ? double.parse(mass(v)) : v)], label: 'Estimated one-rep max from ${mass(first)} to ${mass(all.last.$2)} $massUnit'),
      ],
      gap(8),
      Text('Worked out from your sets. You never have to test it.', style: context.small),
    ];
  }
}

class DayOnePage extends StatefulWidget {
  const DayOnePage({super.key});
  @override
  State<DayOnePage> createState() => _DayOnePageState();
}

class _DayOnePageState extends State<DayOnePage> {
  int _i = 0;
  GymShow? _gym;
  void _go(int i) {
    setState(() => _i = i);
    _gym?.step = i;
  }

  @override
  Widget build(BuildContext context) {
    final s = dayOne[_i], last = _i == dayOne.length - 1;
    final ready = last && app.sessions.isEmpty && c.diff(app.today, app.me.start) <= 0;
    return Sheet(
      head: 'Step ${_i + 1} of ${dayOne.length}',
      progress: (_i + 1) / dayOne.length,
      top: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * .42).clamp(220, 420),
            child: ShowView(() => _gym = GymShow(_i, who: trainerLook), label: 'A walk through a 3D gym. ${s['t']}'),
          ),
        ),
      ),
      foot: [
        if (ready)
          Btn('Start my first workout', () {
            Navigator.of(context).pop();
            askFeeling(context);
          }),
        if (_i == 0)
          Btn('Next', () => _go(1))
        else
          Pair(Btn('Back', () => _go(_i - 1), kind: Kind.line), last ? Btn('Done', () => Navigator.of(context).pop(), kind: ready ? Kind.line : Kind.main) : Btn('Next', () => _go(_i + 1))),
      ],
      children: [
        gap(6),
        Semantics(header: true, liveRegion: true, child: Text(s['t']!, style: context.h1.copyWith(fontSize: 28))),
        gap(10),
        Text(s['b']!, style: context.body.copyWith(fontSize: 17.5)),
        if (s['say'] != null) ...[gap(18), Phrase(s['say']!, s['en']!)],
      ],
    );
  }
}

/// Something to say in German, with its meaning.
class Phrase extends StatelessWidget {
  const Phrase(this.de, this.en, {super.key});
  final String de, en;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(de, locale: const Locale('de'), style: context.h3.copyWith(fontSize: 18.5)), gap(3), Text(en, style: context.soft)],
    ),
  );
}

class LearnPage extends StatelessWidget {
  const LearnPage(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final l = learnPages.firstWhere((x) => x['id'] == id, orElse: () => const {'t': 'Food and drink', 'b': []}), lines = l['b'] as List;
    return Sheet(
      children: [
        Semantics(header: true, child: Text(l['t'], style: context.h1)),
        gap(18),
        if (id == 'food')
          ..._food(context)
        else if (id == 'phrases')
          for (final b in lines) Padding(padding: const EdgeInsets.only(bottom: 10), child: Phrase(b[0], b[1]))
        else
          Rows([for (final b in lines) RowItem(b[0], sub: b[1])]),
      ],
    );
  }

  List<Widget> _food(BuildContext context) {
    final p = app.me, f = c.food(p), cuisines = p.cuisine == 'both' ? ['indian', 'europe'] : [p.cuisine];
    final extra = const {'all': ['meat', 'egg', 'veg'], 'egg': ['egg', 'veg'], 'veg': ['veg'], 'vegan': ['vegan']}[p.diet]!;
    final why = switch (p.goal) {
      'lose' => 'You use roughly ${f.burn} kcal a day. A small gap is enough. Never go below your number to speed things up.',
      'muscle' => 'You use roughly ${f.burn} kcal a day. A small extra helps you grow.',
      _ => 'This keeps your weight about where it is.',
    };
    return [
      if (f.off != null)
        Note(title: 'No numbers for you here', body: f.off!)
      else ...[
        Row(children: [
          Expanded(child: BigNumber('${f.proteinLo} to ${f.proteinHi} g', 'protein a day')),
          const SizedBox(width: 10),
          Expanded(child: BigNumber('about ${f.kcal}', 'kcal a day')),
        ]),
        gap(12),
        Text('$why These are estimates from your profile. Your weekly weight shows if they fit.', style: context.soft),
      ],
      h2(context, 'Easy meals with protein'),
      Rows([for (final k in cuisines) for (final m in [for (final e in extra) ...foods[k]![e]!, ...foods[k]!['all']!]) RowItem(m)]),
      h2(context, 'Around your workout'),
      const Rows([
        RowItem('Before', sub: 'A normal meal 2 to 3 hours before, or a banana 45 minutes before.'),
        RowItem('During', sub: 'Water is enough. Sip between sets.'),
        RowItem('After', sub: 'Your next normal meal with protein, within a few hours. No rush.'),
      ]),
      h2(context, 'Drinks'),
      Text('Tea and coffee count as fluid. Sugar and full-fat milk in them add up, so if you want to lose fat, halve the sugar first.', style: context.soft),
    ];
  }
}

class BigNumber extends StatelessWidget {
  const BigNumber(this.value, this.label, {super.key});
  final String value, label;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 10, 14),
      decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: context.h2.copyWith(fontSize: 23))), gap(2), Text(label, style: context.small)],
      ),
    ),
  );
}

class CardioPage extends StatefulWidget {
  const CardioPage({super.key});
  @override
  State<CardioPage> createState() => _CardioPageState();
}

class _CardioPageState extends State<CardioPage> {
  String _id = 'walk';
  final _focus = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = cardioMachines[_id]!;
    if (app.me.gear != 'gym') return const HomeCardio();
    return Sheet(
      top: MoveStage(_id, slider: false, focus: _focus, height: (MediaQuery.sizeOf(context).height * .4).clamp(220, 380)),
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [for (final e in cardioMachines.entries) Choice(e.value['n'], _id == e.key, () => setState(() {
          _id = e.key;
          _focus.value = null;
        }))]),
        gap(20),
        Semantics(header: true, child: Text(m['n'], style: context.h1)),
        gap(4),
        Text('German: ${m['de']}', style: context.soft),
        gap(12),
        Text(m['how'], style: context.body),
        gap(18),
        h2(context, 'Muscles it works'),
        MusclesWorked(_id, (m) => _focus.value = m, key: ValueKey(_id)),
        gap(22),
        const Note(title: 'How fast?', body: 'Go at a pace where you can still talk in sentences. If you can sing, speed up. If you can only say single words, slow down.'),
      ],
    );
  }
}

/// Cardio without machines.
class HomeCardio extends StatelessWidget {
  const HomeCardio({super.key});
  @override
  Widget build(BuildContext context) => Sheet(
    top: MoveStage('march', slider: false, height: (MediaQuery.sizeOf(context).height * .4).clamp(220, 380)),
    children: [
      Semantics(header: true, child: Text('Cardio without machines', style: context.h1)),
      gap(18),
      const Rows([
        RowItem('Walk briskly', sub: 'The easiest one, and it counts fully. Pick a route with a hill for more.'),
        RowItem('March on the spot', sub: 'Knees up, arms along. Good for rainy days.'),
        RowItem('Take the stairs', sub: 'Up at a steady pace, slowly down.'),
        RowItem('Cycle outside', sub: 'Light gear, quick feet.'),
      ]),
      gap(22),
      const Note(title: 'How fast?', body: 'Go at a pace where you can still talk in sentences. If you can sing, speed up. If you can only say single words, slow down.'),
    ],
  );
}

/// Free guides as books on a shelf.
class ShelfPage extends StatefulWidget {
  const ShelfPage({super.key});
  @override
  State<ShelfPage> createState() => _ShelfPageState();
}

class _ShelfPageState extends State<ShelfPage> {
  ShelfShow? _show;
  int _i = 5;
  @override
  Widget build(BuildContext context) {
    final (title, by, about, url) = shelf[_i];
    return Sheet(
      head: 'Reading shelf',
      top: SizedBox(
        height: (MediaQuery.sizeOf(context).height * .38).clamp(220, 380),
        child: ShowView(
          () => _show = ShelfShow(shelf.length, at: _i, onPick: (i) => setState(() => _i = i)),
          label: 'A shelf with ${shelf.length} books. $title is pulled out',
          onTap: (x, _) => _show?.pick = _i + ((x - .5) * 7).round(),
        ),
      ),
      foot: [Btn('Read it', () => Bridge.open(url))],
      children: [
        Semantics(header: true, liveRegion: true, child: Text(title, style: context.h1.copyWith(fontSize: 27))),
        gap(4),
        Text(by, style: context.soft),
        gap(10),
        Text(about, style: context.body),
        h2(context, 'All guides'),
        Rows([for (final (i, b) in shelf.indexed) RowItem(b.$1, sub: b.$2, onTap: () => _show == null ? Bridge.open(b.$4) : _show!.pick = i)]),
        gap(12),
        Text('All free to read. They belong to their authors and open in your browser.', style: context.small),
      ],
    );
  }
}

class QuestionsPage extends StatelessWidget {
  const QuestionsPage({super.key, this.open});
  final String? open;
  @override
  Widget build(BuildContext context) => Sheet(
    children: [
      Semantics(header: true, child: Text('Questions', style: context.h1)),
      gap(8),
      for (final (q, a) in questions) Fold(q, open: q == open, child: Text(a, style: context.body)),
    ],
  );
}

class SessionPage extends StatelessWidget {
  const SessionPage(this.s, {super.key});
  final Session s;
  @override
  Widget build(BuildContext context) => Sheet(
    foot: [
      Btn('Delete this workout', () => askDelete(context, title: 'Delete this workout?', body: 'Your next weights are worked out without it. You cannot undo this.', yes: 'Delete workout', onYes: () {
        app.deleteDoc(s.key);
        toast(context, 'Workout deleted');
        Navigator.of(context).pop();
      }), kind: Kind.line),
    ],
    children: [
      Semantics(header: true, child: Text(titleOf(s), style: context.h1)),
      gap(6),
      Text('${longDate(s.date)}${s.mins > 0 ? ', ${plural(s.mins, 'minute')}' : ''}${s.cardio > 0 ? ', ${s.cardio} of them cardio' : ''}', style: context.soft),
      gap(18),
      if (s.ex.isNotEmpty)
        Rows([
          for (final e in s.ex)
            RowItem(nameOf(e.id), lead: MovePic(e.id), sub: e.pain ? 'It hurt' : const {'easy': 'Felt easy', 'ok': 'Felt right', 'hard': 'Felt hard'}[e.eff], end: e.sets.map((x) => setText(e.id, x)).join('\n')),
        ]),
    ],
  );
}

class ReadyPage extends StatelessWidget {
  const ReadyPage({super.key});
  @override
  Widget build(BuildContext context) {
    final p = app.me, f = c.food(p), nx = c.next(p, const [], app.today), w = c.workout(p, const [], c.slots(p, c.phaseFor(p, 0)).first, null, app.today);
    final home = p.gear != 'gym';
    return Sheet(
      top: Barbell(done: 0, goal: p.days.length, height: 190),
      foot: [Btn('Go to my Today page', () => Navigator.of(context).pop())],
      children: [
        Semantics(header: true, child: Text('${p.name}, here is your plan', style: context.h1)),
        gap(8),
        Text(c.needsDoctor(p) ? 'Easy walking or cycling until your doctor clears you to lift.' : '${plural(p.days.length, home ? 'workout' : 'visit')} a week, about ${c.minutes(w)} minutes each. Every workout puts plates on your bar.', style: context.body),
        gap(26),
        NumberedSteps([
          home ? ('Get ready', 'Tick off the Today list and clear a space of about 2 by 2 metres before ${nx == null ? 'your first workout' : longDate(nx.date)}.') : ('Get ready', 'Tick off the Today list and pack your bag before ${nx == null ? 'your first visit' : longDate(nx.date)}.'),
          ('Day one', home ? '${w.items.isEmpty ? 'One easy cardio session' : plural(w.items.length, 'exercise')} with a 3D trainer, one step at a time.' : 'A walk through the gym, from the front desk to the way out. Then ${w.items.isEmpty ? 'one easy cardio session' : plural(w.items.length, 'exercise')} with a 3D trainer.'),
          ('Log and grow', 'Enter what you lifted and how it felt. The app sets your next weights.'),
        ]),
        if (f.off != null) Note(body: f.off!) else Note(title: 'Food to aim for', body: '${f.proteinLo} to ${f.proteinHi} g protein and about ${f.kcal} kcal a day. Find meal ideas under Learn.'),
        if (c.isMinor(p)) const Note(title: 'Under 18?', body: 'Most gyms need a parent to sign. Ask for a trainer to show you each machine the first time.'),
      ],
    );
  }
}

/// A line over time, with an optional target.
class LineChart extends StatelessWidget {
  const LineChart(this.points, {super.key, required this.label, this.target});
  final List<(String, double)> points;
  final double? target;
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: Container(
      height: 210,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
      child: CustomPaint(size: Size.infinite, painter: _Line(points.length > 40 ? points.sublist(points.length - 40) : points, target, context.tone)),
    ),
  );
}

class _Line extends CustomPainter {
  _Line(this.x, this.target, this.t);
  final List<(String, double)> x;
  final double? target;
  final Tone t;
  @override
  void paint(Canvas canvas, Size s) {
    final v = [for (final w in x) w.$2, ?target], lo = (v.reduce(math.min) - 1).floorToDouble(), hi = (v.reduce(math.max) + 1).ceilToDouble();
    final span = math.max(1, c.diff(x.first.$1, x.last.$1));
    double px(String d) => 40 + c.diff(x.first.$1, d) / span * (s.width - 48);
    double py(double k) => 8 + (hi - k) / (hi - lo) * (s.height - 38);
    void text(String a, Offset o, {bool right = false, Color? color}) {
      final p = TextPainter(text: TextSpan(text: a, style: TextStyle(fontFamily: 'Archivo', fontSize: 13, color: color ?? t.soft)), textDirection: TextDirection.ltr)..layout();
      p.paint(canvas, right ? o - Offset(p.width, 0) : o);
    }

    final grid = Paint()..color = t.line;
    for (final k in [hi, (hi + lo) / 2, lo]) {
      canvas.drawLine(Offset(40, py(k)), Offset(s.width, py(k)), grid);
      text(kg(k), Offset(0, py(k) - 8));
    }
    if (target != null) {
      final p = Paint()
        ..color = t.ink
        ..strokeWidth = 2;
      for (var a = 40.0; a < s.width; a += 11) {
        canvas.drawLine(Offset(a, py(target!)), Offset(math.min(a + 6, s.width), py(target!)), p);
      }
      text('Target', Offset(s.width, py(target!) - 20), right: true, color: t.ink);
    }
    final path = Path();
    for (final (i, w) in x.indexed) {
      i == 0 ? path.moveTo(px(w.$1), py(w.$2)) : path.lineTo(px(w.$1), py(w.$2));
    }
    canvas.drawPath(path, Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round);
    canvas.drawCircle(Offset(px(x.last.$1), py(x.last.$2)), 6, Paint()..color = accent);
    text(shortDate(x.first.$1), Offset(40, s.height - 16));
    if (x.first.$1 != x.last.$1) text(shortDate(x.last.$1), Offset(s.width, s.height - 16), right: true);
  }

  @override
  bool shouldRepaint(_Line old) => old.x != x || old.t != t || old.target != target;
}
