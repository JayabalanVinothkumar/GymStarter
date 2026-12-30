/// Pages that open on top of the tabs.
library;

import 'package:material_ui/material_ui.dart';

import '../coach.dart' as c;
import '../data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../three/barbell.dart';
import '../three/figure.dart' show Who;
import '../three/gym.dart';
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

/// The trainer with a slider to go through the rep by hand.
class MoveStage extends StatefulWidget {
  const MoveStage(this.id, {super.key, this.height = 330, this.slider = true, this.focus});

  /// The muscle to show alone.
  final ValueNotifier<String?>? focus;
  final String id;
  final double height;
  final bool slider;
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
              child: ShowView(() => _show = StageShow(widget.id, who: trainerLook)..phase = _phase, key: ValueKey(widget.id), label: 'A 3D trainer showing ${exercises[widget.id]?['n'] ?? cardioMachines[widget.id]?['n']}'),
            ),
            Positioned(left: 20, bottom: 4, child: PhaseLabel(_phase)),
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
        foot: [Btn('Swap this in my plan', () => askSwap(context, id), kind: Kind.line)],
        children: [
          Semantics(header: true, child: Text(e['n'], style: context.h1)),
          gap(6),
          Text('On the machine or in class: ${e['de']}', style: context.soft),
          h2(context, 'Muscles it works'),
          MusclesWorked(id, (m) => _focus.value = m),
          h2(context, 'How to do it'),
          HowTo(id),
          if (h.isNotEmpty) ...[
            h2(context, 'Your last times'),
            Rows([for (final x in h) RowItem(shortDate(x.s.date), end: x.e.sets.map((s) => setText(id, s)).join(', '))]),
          ],
        ],
      );
    },
  );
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
    final p = app.me, f = c.food(p), nx = c.next(p, const [], app.today), w = c.workout(p, const [], c.slots(p, c.phase(0)).first, null, app.today);
    return Sheet(
      top: Barbell(done: 0, goal: p.days.length, height: 190),
      foot: [Btn('Go to my Today page', () => Navigator.of(context).pop())],
      children: [
        Semantics(header: true, child: Text('${p.name}, here is your plan', style: context.h1)),
        gap(8),
        Text(c.needsDoctor(p) ? 'Easy walking or cycling until your doctor clears you to lift.' : '${plural(p.days.length, 'visit')} a week, about ${c.minutes(w)} minutes each. Every workout puts plates on your bar.', style: context.body),
        gap(26),
        NumberedSteps([
          ('Get ready', 'Tick off the Today list and pack your bag before ${nx == null ? 'your first visit' : longDate(nx.date)}.'),
          ('Day one', 'A walk through the gym, from the front desk to the way out. Then ${w.items.isEmpty ? 'one easy cardio session' : plural(w.items.length, 'exercise')} with a 3D trainer.'),
          ('Log and grow', 'Enter what you lifted and how it felt. The app sets your next weights.'),
        ]),
        if (f.off != null) Note(body: f.off!) else Note(title: 'Food to aim for', body: '${f.proteinLo} to ${f.proteinHi} g protein and about ${f.kcal} kcal a day. Find meal ideas under Learn.'),
        if (c.isMinor(p)) const Note(title: 'Under 18?', body: 'Most gyms need a parent to sign. Ask for a trainer to show you each machine the first time.'),
      ],
    );
  }
}
