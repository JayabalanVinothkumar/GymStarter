/// The muscles: which ones an exercise works, and the body map of the week.
library;

import 'package:material_ui/material_ui.dart';

import '../coach.dart' as c;
import '../data.dart';
import '../models.dart';
import '../muscles.dart';
import '../state.dart';
import '../theme.dart';
import '../three/figure.dart' show muscleTones;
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
          decoration: BoxDecoration(color: i <= level ? muscleTones[level] : context.tone.line, borderRadius: BorderRadius.circular(3)),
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

/// The whole body, coloured by the sets of the last 7 days.
class BodyPage extends StatefulWidget {
  const BodyPage({super.key});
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

class _BodyPageState extends State<BodyPage> {
  StageShow? _show;
  String? _on;
  bool _back = false;
  late final Map<String, double> _sets = weekSets(app.sessions, app.today);

  void _pick(String? k) {
    setState(() {
      _on = _on == k ? null : k;
      if (_on != null) _back = muscles[_on]!.yaw < 0;
    });
    _show
      ?..focus = _on
      ..back = _back;
  }

  static String _count(double n) => n == n.roundToDouble() ? plural(n.round(), 'set') : '$n sets';

  @override
  Widget build(BuildContext context) {
    final order = muscles.keys.toList(), on = _on;
    order.sort((a, b) => (_sets[b] ?? 0) != (_sets[a] ?? 0) ? (_sets[b] ?? 0).compareTo(_sets[a] ?? 0) : muscles.keys.toList().indexOf(a) - muscles.keys.toList().indexOf(b));
    return Sheet(
      head: 'Your muscles',
      top: SizedBox(
        height: (MediaQuery.sizeOf(context).height * .46).clamp(260, 460),
        child: Stack(
          children: [
            Positioned.fill(
              child: ShowView(
                () => _show = StageShow('stand', who: trainerLook)
                  ..tones = {for (final e in _sets.entries) e.key: (e.value / 3).clamp(0, 3)}
                  ..back = _back,
                label: on == null ? 'A body coloured by the muscles you trained in the last 7 days' : 'The body with the ${muscles[on]!.name.toLowerCase()} highlighted',
              ),
            ),
            Positioned(
              right: 20,
              bottom: 8,
              child: Press(
                onTap: () {
                  setState(() {
                    _back = !_back;
                    _on = null;
                  });
                  _show
                    ?..focus = null
                    ..back = _back;
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(22)),
                  child: Text(_back ? 'Show front' : 'Show back', style: context.h3),
                ),
              ),
            ),
          ],
        ),
      ),
      children: [
        Text(on == null ? 'Last 7 days' : muscles[on]!.name, style: context.h1.copyWith(fontSize: 27)),
        gap(6),
        if (on == null)
          Text(
            _sets.isEmpty ? 'Nothing trained yet. After your first workout, the muscles you used light up here. Tap one to learn what it does.' : 'The stronger the colour, the more sets that muscle got. Helping muscles count half. Tap one to see it alone.',
            style: context.soft,
          )
        else ...[
          Text('${muscles[on]!.does} German: ${muscles[on]!.de}.', style: context.body),
          gap(12),
          Rows([for (final (id, l) in exercisesFor(on).where((x) => exercises.containsKey(x.$1)).take(4)) RowItem(exercises[id]!['n'], sub: levels[l], lead: MovePic(id), onTap: () => go(context, ExercisePage(id)))]),
          gap(12),
          Align(alignment: Alignment.centerLeft, child: LinkText('Show all muscles', () => _pick(on))),
        ],
        h2(context, 'All muscles'),
        Rows([
          for (final k in order)
            Press(
              checked: on == k,
              sink: .985,
              onTap: () => _pick(k),
              child: Container(
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: on == k ? accent.withValues(alpha: .12) : null,
                child: Row(
                  children: [
                    Expanded(child: Text(muscles[k]!.name, style: context.h3)),
                    Text(_sets[k] == null ? 'No sets' : _count(_sets[k]!), style: context.small),
                  ],
                ),
              ),
            ),
        ]),
        gap(14),
        Text('Walking, cycling and the cross trainer work your legs too, but they are not counted in sets.', style: context.small),
      ],
    );
  }
}
