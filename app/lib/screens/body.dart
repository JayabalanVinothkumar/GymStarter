/// The muscles: which ones an exercise works, and the body map of the week.
library;

import 'package:material_ui/material_ui.dart';

import '../coach.dart' as c;
import '../data.dart';
import '../guides.dart';
import '../models.dart';
import '../muscles.dart';
import '../state.dart';
import '../theme.dart';
import '../three/figure.dart' show goldTones, muscleTones;
import '../three/stage.dart';
import '../three/view.dart';
import '../words.dart';
import 'pages.dart';

/// Three bars, filled by how hard a muscle works.
class LevelBars extends StatelessWidget {
  const LevelBars(this.level, {super.key});
  final int level;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      for (var i = 1; i <= 3; i++)
        Container(
          margin: const EdgeInsets.only(left: 3),
          width: 7,
          height: 8.0 + i * 5,
          decoration: BoxDecoration(color: i <= level ? (app.muscleLook ? goldTones : muscleTones)[level] : context.tone.line, borderRadius: BorderRadius.circular(3)),
        ),
    ],
  );
}

/// The muscles of one exercise. Tapping one shows it alone on the 3D body.
class MusclesWorked extends StatefulWidget {
  const MusclesWorked(this.id, this.onFocus, {super.key});
  final String id;
  final ValueChanged<String?> onFocus;
  @override
  State<MusclesWorked> createState() => _MusclesWorkedState();
}

class _MusclesWorkedState extends State<MusclesWorked> {
  String? _on;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Tap a muscle to see it on the bones.', style: context.small),
      gap(8),
      Rows([
        for (final (k, l) in workOf(widget.id))
          Press(
            checked: _on == k,
            sink: .985,
            onTap: () {
              setState(() => _on = _on == k ? null : k);
              widget.onFocus(_on);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: _on == k ? accent.withValues(alpha: .12) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(muscles[k]!.name, style: context.h3)),
                      Text(levels[l]!, style: context.small),
                      const SizedBox(width: 8),
                      ExcludeSemantics(child: LevelBars(l)),
                    ],
                  ),
                  if (_on == k) ...[gap(4), Text('${muscles[k]!.does} German: ${muscles[k]!.de}.', style: context.soft)],
                ],
              ),
            ),
          ),
      ]),
      gap(14),
      Text('What it does for you', style: context.h3),
      gap(4),
      Text(gain[widget.id]!, style: context.body),
    ],
  );
}

/// The whole body. Pick a muscle to see how to train it, or look at the sets of the week.
class BodyPage extends StatefulWidget {
  const BodyPage({super.key, this.week = false, this.muscle});
  final bool week;
  final String? muscle;
  @override
  State<BodyPage> createState() => _BodyPageState();
}

/// Sets per muscle in the 7 days up to [today].
Map<String, double> weekSets(List<Session> all, String today) {
  final from = c.addDays(today, -6);
  return setsPerMuscle([
    for (final s in all)
      if (s.date.compareTo(from) >= 0 && s.date.compareTo(today) <= 0)
        for (final e in s.ex) (e.id, e.sets.length),
  ]);
}

/// "Not much" to "a lot", in words, next to a bar with the sets of a week.
class MuscleBars extends StatelessWidget {
  const MuscleBars(this.sets, {super.key, this.onTap, this.on});
  final Map<String, double> sets;
  final ValueChanged<String>? onTap;
  final String? on;

  static String count(double n) => n == n.roundToDouble() ? plural(n.round(), 'set') : '${n.toStringAsFixed(1)} sets';

  @override
  Widget build(BuildContext context) {
    final keys = muscles.keys.where((k) => (sets[k] ?? 0) > 0).toList()..sort((a, b) => sets[b]!.compareTo(sets[a]!));
    final none = [for (final k in muscles.keys) if ((sets[k] ?? 0) == 0) muscles[k]!.name.toLowerCase()];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Rows([
          for (final k in keys)
            Press(
              onTap: onTap == null ? () => go(context, BodyPage(muscle: k)) : () => onTap!(k),
              checked: onTap == null ? null : on == k,
              sink: .985,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                color: on == k ? accent.withValues(alpha: .12) : null,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(muscles[k]!.name, style: context.h3)),
                        Text(count(sets[k]!), style: context.small),
                        SizedBox(width: 78, child: Text(c.zone(sets[k]!), textAlign: TextAlign.end, style: context.small.copyWith(color: context.tone.ink, fontWeight: FontWeight.w600))),
                      ],
                    ),
                    gap(7),
                    Progress(sets[k]! / 20),
                  ],
                ),
              ),
            ),
        ]),
        gap(10),
        if (none.isNotEmpty) Text('No sets for: ${none.join(', ')}.', style: context.small),
        gap(4),
        Text('Under 4 sets a week is light, 4 to 9 good, 10 to 20 high. A rule of thumb. Helping muscles count half.', style: context.small),
      ],
    );
  }
}

class _BodyPageState extends State<BodyPage> {
  StageShow? _show;
  String? _on;
  late bool _week = widget.week;
  late String _gear = app.me.gear;
  final _scroll = ScrollController();
  late final Map<String, double> _sets = weekSets(app.sessions, app.today);
  late final Map<String, double> _planned = c.program(app.me, app.sessions, app.today).where((w) => w.now).firstOrNull?.muscles ?? const {};

  @override
  void initState() {
    super.initState();
    _on = widget.muscle;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Map<String, double> get _shown => _sets.isEmpty ? _planned : _sets;
  Map<String, double> get _tones => _on != null ? {_on!: 3} : _week ? {for (final e in _shown.entries) e.key: (e.value / 3).clamp(0, 3)} : const {};

  void _paint() => _show?.tones = _tones;

  void _pick(String? k) {
    if (k == null) return;
    setState(() => _on = _on == k ? null : k);
    final back = _on != null && muscles[_on]!.yaw < 0;
    if (_on != null && (_show?.face != null || back != _show?.back)) {
      _show
        ?..face = null
        ..back = back;
    }
    _paint();
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final on = _on;
    return Sheet(
      head: 'Your muscles',
      controller: _scroll,
      top: SizedBox(
        height: (MediaQuery.sizeOf(context).height * .46).clamp(260, 460),
        child: Stack(
          children: [
            Positioned.fill(
              child: ShowView(
                () => _show = StageShow('stand', who: trainerLook)
                  ..tones = _tones
                  ..muscleLook = app.muscleLook
                  ..back = on != null && muscles[on]!.yaw < 0,
                label: on == null ? (_week ? 'A body coloured by the muscles of your week' : 'A body with all its muscles. Pick one from the list') : 'The body with the ${muscles[on]!.name.toLowerCase()} highlighted',
                onTap: (x, y) => _pick(_show?.muscleAt(x, y)),
                onReady: (_) => setState(() {}),
              ),
            ),
            Positioned.fill(bottom: null, child: StageControls(() => _show)),
          ],
        ),
      ),
      children: [
        Row(
          children: [
            for (final (w, t) in const [(false, 'Muscles'), (true, 'My week')]) ...[
              if (w) const SizedBox(width: 8),
              Expanded(
                child: Choice(t, _week == w, () {
                  setState(() {
                    _week = w;
                    _on = null;
                  });
                  _paint();
                }, wide: true),
              ),
            ],
          ],
        ),
        gap(18),
        if (on != null) ..._muscle(context, on) else if (_week) ..._weekView(context) else ..._all(context),
      ],
    );
  }

  List<Widget> _all(BuildContext context) => [
    Text('Which muscle?', style: context.h1.copyWith(fontSize: 27)),
    gap(6),
    Text('Tap it on the figure or pick it here. You get exercises, a warm-up and a stretch.', style: context.soft),
    gap(14),
    Wrap(spacing: 8, runSpacing: 8, children: [for (final e in muscles.entries) Choice(e.value.name, false, () => _pick(e.key))]),
  ];

  List<Widget> _weekView(BuildContext context) => [
    Text(_sets.isEmpty ? 'This week in your plan' : 'Last 7 days', style: context.h1.copyWith(fontSize: 27)),
    gap(6),
    Text(_sets.isEmpty ? 'Nothing trained in the last 7 days. So this is what your plan does for each muscle in a week.' : 'The brighter the colour, the more sets that muscle got.', style: context.soft),
    gap(14),
    MuscleBars(_shown, onTap: _pick, on: _on),
    gap(14),
    Text('Walking, cycling and the cross trainer work your legs too, but they are not counted in sets.', style: context.small),
  ];

  List<Widget> _muscle(BuildContext context, String on) {
    final m = muscles[on]!, fits = [for (final (id, l) in exercisesFor(on)) if (exercises.containsKey(id) && hasGear(_gear, id)) (id, l)];
    final (warm, stretch) = care[on]!;
    return [
      Text(m.name, style: context.h1.copyWith(fontSize: 27)),
      gap(6),
      Text('${m.does} German: ${m.de}.', style: context.body),
      gap(4),
      LinkText('Show all muscles', () => _pick(on)),
      h2(context, 'Exercises'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final g in gears.entries) Choice(g.value, _gear == g.key, () => setState(() => _gear = g.key))]),
      gap(12),
      if (fits.isEmpty)
        Text('Nothing here for this equipment. Try the next one.', style: context.soft)
      else
        Rows([for (final (id, l) in fits) RowItem(nameOf(id), sub: '${levels[l]}, ${gears[gearOf(id)]!.toLowerCase()}', lead: MovePic(id), onTap: () => go(context, ExercisePage(id)))]),
      h2(context, 'Before and after'),
      Rows([RowItem('Warm up', sub: warm), RowItem('Stretch', sub: '$stretch Hold for 30 seconds, no bouncing.')]),
    ];
  }
}
