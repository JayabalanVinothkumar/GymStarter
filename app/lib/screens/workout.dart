/// The workout: the 3D stage on top, the set you are doing below it.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../bridge.dart';
import '../coach.dart' as c;
import '../data.dart';
import '../models.dart';
import '../state.dart';
import '../theme.dart';
import '../three/stage.dart';
import '../three/view.dart';
import '../words.dart';
import 'body.dart';
import 'pages.dart';

void openWorkout(BuildContext context) {
  Bridge.wake();
  go(context, const WorkoutPage());
}

int get _now => DateTime.now().millisecondsSinceEpoch;

class WorkoutPage extends StatefulWidget {
  const WorkoutPage({super.key});
  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  StageShow? _show;
  final _phase = ValueNotifier<Phase?>(null);
  Spot _spot = Spot.move;
  int? _editing; // a finished set opened again
  Timer? _timer;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phase.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _tick() {
    final l = app.live;
    if (l == null || !mounted) return;
    if (l.rest != null && _now >= l.rest!) {
      Bridge.beep();
      app.edit((l) => l.rest = null);
      _look(Spot.move);
    } else if (l.timers.values.any((e) => _now >= e)) {
      Bridge.beep();
      app.edit((l) => l.timers.removeWhere((_, e) => _now >= e));
    } else if (l.rest != null || l.timers.isNotEmpty) {
      setState(() {});
    }
  }

  void _look(Spot s) {
    setState(() => _spot = s);
    _show?.spot = s;
  }

  void _step(int by) {
    app.edit((l) => l
      ..step = (l.step + by).clamp(0, l.stages.length - 1)
      ..rest = null);
    _editing = null;
    _spot = Spot.move;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _finish() {
    final f = app.finish();
    if (f == null) {
      ask(context, 'No sets ticked yet', (cx) => [
        Text('Tap "Set done" after each set, so the app can plan your next weights.', style: cx.soft),
        gap(18),
        Btn('Go back', () => Navigator.of(cx).pop()),
        gap(10),
        Btn('Throw this workout away', () => _discard(cx), kind: Kind.line),
      ]);
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DonePage(f)));
  }

  void _discard(BuildContext sheet) {
    Navigator.of(sheet).pop();
    Navigator.of(context).pop();
    app.setLive(null);
  }

  void _leave() => ask(context, 'Pause this workout?', (cx) => [
    Text('Your sets are saved. You can continue from the Today page.', style: cx.soft),
    gap(18),
    Btn('Pause', () {
      Navigator.of(cx).pop();
      Navigator.of(context).pop();
    }),
    gap(10),
    Btn('Finish and save now', () {
      Navigator.of(cx).pop();
      _finish();
    }, kind: Kind.line),
    gap(10),
    Btn('Throw this workout away', () => _discard(cx), kind: Kind.line),
    gap(10),
    Btn('Keep training', () => Navigator.of(cx).pop(), kind: Kind.line),
  ]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final l = app.live;
      if (l == null) return const Scaffold();
      final st = l.stages, pos = l.step.clamp(0, st.length - 1), s = st[pos], last = pos == st.length - 1;
      final head = '${l.w.title}, ${pos + 1} of ${st.length}', done = (pos + 1) / st.length;
      Widget nav(String t, {bool strong = true}) {
        final n = last ? Btn('Finish workout', _finish) : Btn(t, () => _step(1), kind: strong ? Kind.main : Kind.line);
        return pos == 0 ? n : Pair(Btn('Back', () => _step(-1), kind: Kind.line), n);
      }

      return switch (s) {
        'warm' || 'card' => _countdown(l, s, head, done, nav(s == 'warm' ? 'I am warm' : 'Continue')),
        'cool' => _cool(head, done, nav('')),
        _ => _exercise(l, int.parse(s), head, done, nav),
      };
    },
  );

  double get _stageHeight => (MediaQuery.sizeOf(context).height * .36).clamp(210, 360);

  Widget _countdown(Live l, String k, String head, double done, Widget nav) {
    final warm = k == 'warm', min = warm ? l.w.warm : l.w.cardio, end = l.timers[k];
    final left = end == null ? min * 60 : math.max(0, ((end - _now) / 1000).ceil());
    return Sheet(
      head: head,
      progress: done,
      onClose: _leave,
      controller: _scroll,
      top: SizedBox(height: _stageHeight, child: ShowView(() => StageShow(warm ? 'walk' : 'bike', who: trainerLook), key: ValueKey(k), label: warm ? 'Walking on a treadmill' : 'Riding a bike')),
      foot: [nav],
      children: [
        Semantics(header: true, child: Text(warm ? 'Warm up' : 'Cardio', style: context.h1)),
        gap(6),
        Text(warm ? 'Treadmill, bike or cross trainer. Easy pace, you can speak in full sentences.' : 'Pick any machine. Keep a pace where you can still talk.', style: context.soft),
        gap(10),
        Text(clock(left), textAlign: TextAlign.center, style: context.h1.copyWith(fontSize: 68, fontFeatures: const [FontFeature.tabularFigures()])),
        gap(12),
        Btn(end == null ? 'Start $min minutes' : 'Restart timer', () {
          Bridge.wake();
          app.edit((l) => l.timers[k] = _now + min * 60000);
        }, kind: Kind.line),
        if (warm) Padding(padding: const EdgeInsets.only(top: 16), child: Text('Then do one very light set of 10 reps on your first exercise before the real sets.', style: context.small)),
      ],
    );
  }

  Widget _cool(String head, double done, Widget nav) => Sheet(
    head: head,
    progress: done,
    onClose: _leave,
    foot: [nav],
    children: [
      Semantics(header: true, child: Text('Cool down', style: context.h1)),
      gap(6),
      Text('Walk slowly for 2 to 3 minutes, then hold each stretch for 30 seconds. No bouncing.', style: context.soft),
      gap(18),
      const Rows([
        RowItem('Front of the thigh', sub: 'Hold a wall and pull one heel to your bottom.'),
        RowItem('Back of the thigh', sub: 'One heel on a low step, leg straight, lean forward from the hips.'),
        RowItem('Chest', sub: 'Forearm on a door frame, turn your body away.'),
        RowItem('Upper back', sub: 'Hug yourself and round your shoulders.'),
      ]),
    ],
  );

  Widget _exercise(Live l, int i, String head, double done, Widget Function(String, {bool strong}) nav) {
    final it = l.w.items[i], g = l.log[i], id = it.id, e = exercises[id]!, lifted = e['unit'] == 'kg', step = stepOf(id);
    final open = g.sets.indexWhere((s) => !s.ok), cur = _editing ?? open, set = cur < 0 ? null : g.sets[cur];
    final left = l.rest == null ? 0 : math.max(0, ((l.rest! - _now) / 1000).ceil()), resting = left > 0;

    void weigh(double w) => app.edit((l) {
      // The new weight counts for this set and the ones after it.
      for (final (j, s) in l.log[i].sets.indexed) {
        if (j == cur || (j > cur && !s.ok)) s.w = w;
      }
      _show?.weight = w;
    });
    void rep(int by) => app.edit((l) => l.log[i].sets[cur].r = math.max(1, set!.r + by * (e['unit'] == 'sec' ? 5 : 1)));
    void finishSet() {
      Bridge.wake();
      final reopened = _editing != null;
      app.edit((l) {
        l.log[i].sets[cur].ok = true;
        if (!l.log[i].done && !reopened) l.rest = _now + it.rest * 1000;
      });
      _editing = null;
      if (!reopened) _look(l.log[i].done ? Spot.move : Spot.rest);
    }

    void skipRest() {
      app.edit((l) => l.rest = null);
      _look(Spot.move);
    }

    final alts = [for (final a in e['alt'] as List) if (c.allowed(app.me, a) && !l.log.any((x) => x.id == a)) a as String];
    return Sheet(
      head: head,
      progress: done,
      onClose: _leave,
      controller: _scroll,
      top: SizedBox(
        height: _stageHeight,
        child: Stack(
          children: [
            Positioned.fill(
              child: ShowView(
                () => _show = StageShow(id, who: trainerLook, step: step, weight: set?.w ?? it.load.w)
                  ..phase = _phase
                  ..restLeft = (() => app.live?.rest == null ? 0 : math.max(0, (app.live!.rest! - _now) / 1000))
                  ..spot = resting ? Spot.rest : Spot.move,
                key: ValueKey('$i$id'),
                vertical: _spot == Spot.weight && lifted,
                label: resting ? 'Rest timer' : 'A 3D trainer showing ${e['n']}',
                onReady: (_) {
                  if (resting && _spot != Spot.rest) setState(() => _spot = Spot.rest);
                },
              ),
            ),
            if (_spot == Spot.move && !resting) Positioned(left: 20, top: 8, child: PhaseLabel(_phase)),
            if (resting)
              Positioned(
                left: 20,
                right: 20,
                bottom: 8,
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        label: 'Rest, $left seconds left',
                        excludeSemantics: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [Text('Rest', style: context.h3), Text(clock(left), style: context.h1.copyWith(fontSize: 46, fontFeatures: const [FontFeature.tabularFigures()]))],
                        ),
                      ),
                    ),
                    _Pill('+30 s', () => app.edit((l) => l.rest = math.max(l.rest ?? 0, _now) + 30000)),
                    const SizedBox(width: 8),
                    _Pill('Skip', skipRest),
                  ],
                ),
              )
            else if (lifted && set != null)
              Positioned(
                left: 20,
                bottom: 6,
                child: _Switch(weight: _spot == Spot.weight, onChanged: (w) {
                  _show?.onWeight = weigh;
                  _look(w ? Spot.weight : Spot.move);
                }),
              ),
            if (_spot == Spot.weight && !resting && lifted)
              Positioned(
                right: 20,
                top: 10,
                width: 104,
                child: IgnorePointer(child: Text(_show?.trainer.stack != null ? 'Drag up or down to move the pin' : 'Swipe along the rack', textAlign: TextAlign.end, style: context.small)),
              ),
          ],
        ),
      ),
      foot: [
        if (set != null) Btn(_editing != null ? 'Save set ${cur + 1}' : 'Set ${cur + 1} done', finishSet),
        nav(g.done ? 'Next' : 'Skip to next', strong: g.done && _editing == null),
      ],
      children: [
        Semantics(header: true, child: Text(e['n'], style: context.h1.copyWith(fontSize: 27))),
        gap(2),
        Text([e['de'], if (e['per'] != null) 'weight ${e['per']}', ?e['per2']].join(', '), style: context.soft),
        gap(14),
        Row(
          children: [
            for (final (j, s) in g.sets.indexed) ...[
              if (j > 0) const SizedBox(width: 8),
              Expanded(child: _SetTile(j, s, id, on: j == cur, onTap: !s.ok ? null : () => setState(() => _editing = _editing == j ? null : j))),
            ],
          ],
        ),
        gap(12),
        if (set != null) ...[
          Row(
            children: [
              if (lifted) ...[
                Expanded(
                  child: Stepper2(
                    value: kg(set.w),
                    unit: 'kg',
                    active: _spot == Spot.weight,
                    onLess: () => weigh(math.max(0, ((set.w - step) * 100).round() / 100)),
                    onMore: () => weigh(((set.w + step) * 100).round() / 100),
                    onTap: () {
                      _show?.onWeight = weigh;
                      if (!resting) _look(_spot == Spot.weight ? Spot.move : Spot.weight);
                    },
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(child: Stepper2(value: '${set.r}', unit: e['unit'] == 'sec' ? 'seconds' : 'reps', onLess: () => rep(-1), onMore: () => rep(1))),
            ],
          ),
          gap(12),
          Text(it.load.why, style: context.soft),
        ] else ...[
          gap(6),
          Text('How did it feel?', style: context.h3),
          gap(10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (k, t) in const [('easy', 'Easy'), ('ok', 'Just right'), ('hard', 'Very hard')]) Choice(t, g.eff == k, () => app.edit((l) => l.log[i].eff = k)),
              Choice('It hurt', g.pain, () => app.edit((l) => l.log[i].pain = !g.pain)),
            ],
          ),
          if (g.pain) ...[
            gap(14),
            const Note(title: 'Leave this one for today', body: 'Next time the app goes lighter. If a joint hurts, or it does not fade in a few days, see a doctor.', strong: true),
          ],
        ],
        gap(14),
        Fold('How to do it', key: ValueKey('how$id'), open: c.past(app.sessions, id).isEmpty && !g.sets.any((s) => s.ok), child: HowTo(id)),
        Fold('Muscles it works', key: ValueKey('muscles$id'), child: MusclesWorked(id, (m) {
          if (_spot == Spot.weight) _look(Spot.move);
          _show?.focus = m;
        })),
        Fold('Machine taken, or not for you?', key: ValueKey('swap$id'), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ask "Wie viele Sätze hast du noch?" or do another exercise first. You can also swap it for today:', style: context.body),
            gap(12),
            if (alts.isEmpty) Text('No other option fits today. Skip it with the button below.', style: context.soft),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in alts)
                Choice(nameOf(a), false, () {
                  app.swapLive(i, a);
                  _editing = null;
                  _spot = Spot.move;
                  _scroll.jumpTo(0);
                }),
            ]),
          ],
        )),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.onTap);
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(16)),
      child: Text(text, style: context.h3.copyWith(fontSize: 16)),
    ),
  );
}

/// Switches the stage between the movement and the weight.
class _Switch extends StatelessWidget {
  const _Switch({required this.weight, required this.onChanged});
  final bool weight;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(16)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (v, t) in const [(false, 'Move'), (true, 'Weight')])
          Press(
            onTap: () => onChanged(v),
            selected: v == weight,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 42, minWidth: 72),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: v == weight ? accent : Colors.transparent, borderRadius: BorderRadius.circular(13)),
              child: Text(t, style: context.h3.copyWith(fontSize: 15, color: v == weight ? onAccent : null)),
            ),
          ),
      ],
    ),
  );
}

class _SetTile extends StatelessWidget {
  const _SetTile(this.i, this.s, this.id, {required this.on, this.onTap});
  final int i;
  final LiveSet s;
  final String id;
  final bool on;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final ink = s.ok ? onAccent : context.tone.ink;
    return Press(
      onTap: onTap,
      label: 'Set ${i + 1}, ${s.ok ? 'done, ${setText(id, (w: s.w, r: s.r))}, tap to change' : on ? 'now' : 'to do'}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: s.ok ? accent : context.tone.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? context.tone.ink : s.ok ? accent : context.tone.card, width: 2.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Set ${i + 1}', style: context.small.copyWith(color: s.ok ? onAccent : context.tone.soft)),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(setText(id, (w: s.w, r: s.r)), style: context.h3.copyWith(color: ink))),
                ],
              ),
            ),
            if (s.ok) const Icon(Icons.check_rounded, color: onAccent, size: 20),
          ],
        ),
      ),
    );
  }
}

/// A line that opens to show more.
class Fold extends StatefulWidget {
  const Fold(this.title, {super.key, required this.child, this.open = false});
  final String title;
  final Widget child;
  final bool open;
  @override
  State<Fold> createState() => _FoldState();
}

class _FoldState extends State<Fold> {
  late bool _open = widget.open;
  @override
  void didUpdateWidget(Fold old) {
    super.didUpdateWidget(old);
    if (old.open && !widget.open) _open = false; // the first set is done, they know it now
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 10),
    decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: Press(
            onTap: () => setState(() => _open = !_open),
            sink: .985,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(child: Text(widget.title, style: context.h3)),
                AnimatedRotation(turns: _open ? .5 : 0, duration: const Duration(milliseconds: 220), child: Icon(Icons.expand_more_rounded, color: context.tone.ink)),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 18), child: widget.child) : const SizedBox(width: double.infinity),
        ),
      ],
    ),
  );
}

class DonePage extends StatelessWidget {
  const DonePage(this.f, {super.key});
  final Finished f;
  @override
  Widget build(BuildContext context) {
    final w = c.week(app.me, app.sessions, app.today), nx = c.next(app.me, app.sessions, c.addDays(app.today, 1));
    return Sheet(
      top: Barbell(done: w.done, goal: w.goal, height: (MediaQuery.sizeOf(context).height * .36).clamp(200, 340)),
      foot: [Btn('Done', () => Navigator.of(context).pop())],
      children: [
        Semantics(header: true, child: Text(f.first ? 'You did your first workout' : w.done >= w.goal ? 'Week complete' : 'Workout done', style: context.h1.copyWith(fontSize: 38))),
        gap(12),
        Text('${plural(f.mins, 'minute')}${f.sets > 0 ? ' and ${plural(f.sets, 'set')}' : ''}. That is ${w.done} of ${w.goal} this week.', style: context.body.copyWith(fontSize: 17.5)),
        gap(16),
        if (f.ups.isNotEmpty) Note(title: 'More weight than last time', body: f.ups.join(', '), strong: true),
        if (f.pain) const Note(body: 'Something hurt today. Rest it, and see a doctor if it does not fade.'),
        Text('${f.first && f.sets > 0 ? 'Expect sore muscles tomorrow or the day after. That is normal and passes. ' : ''}Drink some water and eat a meal with protein.${nx == null ? '' : ' Next: ${sessionTypes[nx.type]!.toLowerCase()} ${when(nx.date)}.'}', style: context.soft),
        if (f.sets > 0) ...[gap(16), Rows([RowItem('See the muscles you worked', sub: 'On a 3D body, for the last 7 days', onTap: () => go(context, const BodyPage()))])],
      ],
    );
  }
}
