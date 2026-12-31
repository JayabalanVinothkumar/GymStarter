/// The five tabs.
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
import '../three/bag.dart';
import '../three/view.dart';
import '../words.dart';
import 'body.dart';
import 'form.dart';
import 'more.dart';
import 'pages.dart';
import 'sheets.dart';
import 'workout.dart';

const _tabs = [
  ('Today', Icons.fitness_center_rounded),
  ('Plan', Icons.calendar_today_rounded),
  ('Bag', Icons.shopping_bag_outlined),
  ('Learn', Icons.menu_book_rounded),
  ('Me', Icons.person_outline_rounded),
];

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _tab = 0;
  void _open(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      if (!app.hasProfile) {
        _tab = 0;
        return const Welcome();
      }
      final page = switch (_tab) { 0 => Today(onTab: _open), 1 => const Plan(), 2 => const Bag(), 3 => const Learn(), _ => const Me() };
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: context.calm ? Duration.zero : const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            layoutBuilder: (now, _) => now ?? const SizedBox(),
            child: Center(key: ValueKey('$_tab${app.me.id}'), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: page)),
          ),
        ),
        bottomNavigationBar: _Bar(_tab, _open),
      );
    },
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.at, this.onTap);
  final int at;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => Container(
    color: context.tone.card,
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom * .7),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Row(
          children: [
            for (final (i, (name, icon)) in _tabs.indexed)
              Expanded(
                child: Press(
                  onTap: () => onTap(i),
                  selected: i == at,
                  sink: .9,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          width: i == at ? 56 : 40,
                          height: 32,
                          decoration: BoxDecoration(color: i == at ? accent : accent.withValues(alpha: 0), borderRadius: BorderRadius.circular(16)),
                          child: Icon(icon, size: 21, color: i == at ? onAccent : context.tone.soft),
                        ),
                        gap(3),
                        Text(name, style: TextStyle(fontSize: 12.5, height: 1.2, fontWeight: i == at ? FontWeight.w600 : FontWeight.w400, color: i == at ? context.tone.ink : context.tone.soft)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// The top line with the person and one fact.
class _Top extends StatelessWidget {
  const _Top([this.right = '']);
  final String right;
  @override
  Widget build(BuildContext context) {
    Watch.on(context);
    return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Press(
          label: '${app.me.name}, switch profile',
          onTap: () => askPeople(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: context.tone.ink, border: Border.all(color: accent, width: 3)),
                  child: Text(app.me.name.trim().isEmpty ? 'M' : app.me.name.trim().characters.first.toUpperCase(), style: TextStyle(fontFamily: 'Archivo Wide', fontSize: 15, height: 1.1, color: context.tone.bg)),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 170), child: Text(app.me.name, overflow: TextOverflow.ellipsis, style: context.h3)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(right, textAlign: TextAlign.end, style: context.h3.copyWith(color: context.tone.soft))),
      ],
    ),
  );
  }
}

Widget _page(List<Widget> children) => ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 36), children: children);
Widget _title(BuildContext context, String t) => Semantics(header: true, child: Text(t, style: context.h1));

/// Runs past the page margin, to both edges.
class _Wide extends StatelessWidget {
  const _Wide(this.height, this.child);
  final double height;
  final Widget child;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(builder: (_, b) => OverflowBox(maxWidth: b.maxWidth + 40, minWidth: b.maxWidth + 40, child: child)),
  );
}

// ---------- Today ----------
class Today extends StatelessWidget {
  const Today({super.key, required this.onTab});
  final ValueChanged<int> onTab;

  void _follow(BuildContext context, String go0) {
    final p = go0.split(':'), v = p.length > 1 ? p[1] : '';
    switch (p[0]) {
      case 'edit':
        openForm(context, edit: app.me);
      case 'swap':
        askSwap(context, v);
      case 'learn':
        go(context, LearnPage(v));
      case 'weigh':
        askWeight(context);
      case 'ex':
        go(context, ExercisePage(v));
      default:
        onTab(1);
    }
  }

  static const _links = {'edit': 'Open my profile', 'swap': 'Swap it', 'learn': 'Read more', 'weigh': 'Log weight', 'ex': 'See the exercise', 'tab': 'See my plan'};

  @override
  Widget build(BuildContext context) {
    final p = app.me, t = app.today, ss = app.sessions, w = c.week(p, ss, t), nx = c.next(p, ss, t);
    final tips = c.advise(p, ss, app.weights, t);
    String head, sub;
    final act = <Widget>[], body = <Widget>[];
    void walk() => go(context, const DayOnePage());
    final home = p.gear != 'gym', visit = home ? 'workout' : 'visit';
    if (app.training) {
      head = 'Workout in progress';
      sub = 'Your sets are saved. Pick up where you stopped.';
      act.add(Btn('Continue workout', () => openWorkout(context)));
    } else if (ss.isEmpty) {
      final left = c.diff(t, p.start), all = [for (final g in prepGroups) for (final i in g['items'] as List) if (_fits(i)) i[0]], ok = all.where((i) => p.ticks[i] == true).length;
      if (left > 0) {
        head = left == 1 ? 'Your first $visit is tomorrow' : '$left days until your first $visit';
        sub = '$ok of ${all.length} things ready. Tick them off and day one will feel easy.';
        if (!home) act.add(Btn('Walk through day one', walk));
        if (home) act.add(Btn('See my 12 weeks', () => go(context, const ProgramPage())));
      } else {
        head = 'Day one';
        sub = home ? 'Clear some space and fill a bottle. The app takes you through each exercise.' : 'Take the short 3D walk first. Then start your workout and the app takes you through each exercise.';
        if (home) {
          act.add(Btn('Start my first workout', () => askFeeling(context)));
        } else {
          act
            ..add(Btn('Start the day-one walk', walk))
            ..add(Btn('Go straight to the workout', () => askFeeling(context), kind: Kind.line));
        }
      }
      body.addAll(_prep(context, left > 1 ? prepGroups : left == 1 ? [...prepGroups.skip(1), prepGroups[0]] : [prepGroups[2], prepGroups[0]]));
    } else if (ss.any((s) => s.date == t)) {
      head = 'Done for today';
      sub = '${nx == null ? '' : 'Next up: ${sessionTypes[nx.type]!.toLowerCase()} ${when(nx.date)}. '}Eat, drink and sleep well.';
    } else if (nx != null && nx.date == t) {
      final k = c.workout(p, ss, nx.type, null, t);
      head = k.title;
      sub = k.type == 'cardio' ? '${k.cardio} minutes at a pace where you can still talk.' : '${plural(k.items.length, 'exercise')}, about ${c.minutes(k)} minutes.';
      act.add(Btn('Start workout', () => askFeeling(context)));
      if (k.items.isNotEmpty) body.addAll([h2(context, 'In this workout'), WorkoutList(k)]);
    } else {
      head = 'Rest day';
      sub = 'Your muscles grow today.${nx == null ? '' : ' Next: ${sessionTypes[nx.type]!.toLowerCase()} ${when(nx.date)}.'}';
      act.add(Btn('Train anyway', () => askFeeling(context), kind: Kind.line));
      body.addAll([
        h2(context, 'Good for a rest day'),
        Rows([
          for (final (k, a, b) in const [('walk', 'Walk for 20 to 30 minutes', 'It helps sore muscles recover'), ('protein', 'Protein in every meal', 'Dal, curd, eggs, fish, tofu or chicken'), ('sleep', 'In bed on time', 'Aim for 7 hours or more')])
            RowItem(a, sub: b, checked: p.ticks['$t-$k'] ?? false, onTap: () => app.toggleTick('$t-$k')),
        ]),
      ]);
    }
    return _page([
      _Top('${w.done} of ${w.goal} this week'),
      _Wide(212, Barbell(done: w.done, goal: w.goal, height: 212)),
      Semantics(header: true, child: Text(head, style: context.h1.copyWith(fontSize: 36))),
      gap(8),
      Text(sub, style: context.body.copyWith(fontSize: 17)),
      if (act.isNotEmpty) gap(18),
      for (final (i, a) in act.indexed) Padding(padding: EdgeInsets.only(top: i > 0 ? 10 : 0), child: a),
      if (app.store.broken) ...[gap(16), const Note(title: 'Your phone is not saving', body: 'This browser blocks storage, so your data is lost when you close it. Turn off private browsing and open First Rep again.', strong: true)],
      if (tips.isNotEmpty) ...[
        h2(context, 'Your guide says'),
        for (final a in tips.take(3))
          Note(title: a.title, body: a.body, strong: RegExp('doctor|hurting|fast').hasMatch(a.title), link: a.go == null ? null : _links[a.go!.split(':')[0]], onLink: () => _follow(context, a.go!)),
      ],
      ...body,
    ]);
  }

  /// Some points are only for people with a health answer, some only for the gym.
  static bool _fits(List i) => (i.length < 3 || app.me.health) && (app.me.gear == 'gym' || !const {'trial', 'visit', 'contract', 'buy', 'pack', 'card'}.contains(i[0]));

  List<Widget> _prep(BuildContext context, List<Map<String, dynamic>> groups) => [
    for (final g in groups) ...[
      h2(context, g['t']),
      Rows([
        for (final i in g['items'] as List)
          if (_fits(i)) RowItem(i[1], checked: app.me.ticks[i[0]] ?? false, onTap: () => app.toggleTick(i[0])),
      ]),
    ],
  ];
}

class WorkoutList extends StatelessWidget {
  const WorkoutList(this.w, {super.key});
  final Workout w;
  @override
  Widget build(BuildContext context) => Rows([
    for (final i in w.items)
      RowItem(nameOf(i.id), sub: '${i.sets} sets of ${repText(i.id, i.reps)}', lead: MovePic(i.id), end: unitOf(i.id) == 'kg' ? '${mass(onRack(i.id, i.load.w))} $massUnit' : null, onTap: () => go(context, ExercisePage(i.id))),
    if (w.cardio > 0) RowItem('${w.cardio} minutes of cardio', sub: app.me.gear == 'gym' ? 'Walk, bike or cross trainer' : 'Walk, stairs or marching on the spot', lead: MovePic(app.me.gear == 'gym' ? 'walk' : 'march'), onTap: () => go(context, const CardioPage())),
  ]);
}

RowItem _sessionRow(BuildContext context, Session s) => RowItem(
  titleOf(s),
  sub: '${shortDate(s.date)}${s.mins > 0 ? ', ${plural(s.mins, 'minute')}' : ''}',
  end: s.ex.isEmpty ? null : plural(s.ex.length, 'exercise'),
  onTap: () => go(context, SessionPage(s)),
);

// ---------- Plan ----------
class Plan extends StatefulWidget {
  const Plan({super.key});
  @override
  State<Plan> createState() => _PlanState();
}

class _PlanState extends State<Plan> {
  String? _day;
  @override
  Widget build(BuildContext context) {
    Watch.on(context);
    final p = app.me, t = app.today, ss = app.sessions, nx = c.next(p, ss, t);
    final later = ss.isEmpty && nx != null && c.monday(nx.date).compareTo(t) > 0, w = c.week(p, ss, t, later ? nx.date : t);
    final n = c.doneFor(p, c.lifts(ss).length), ph = c.phase(n);
    final sel = w.days.where((d) => d.date == _day).firstOrNull ?? w.days.where((d) => d.type != null && d.done.isEmpty && d.date.compareTo(t) >= 0).firstOrNull ?? w.days.where((d) => d.today).firstOrNull ?? w.days.first;
    final k = sel.type == null ? null : c.workout(p, ss, sel.type!, null, t);
    final phases = [
      if (p.exp == 'new') ('Learn', 'Workouts 1 to 6. Two sets, light weights, whole body. You learn the moves.'),
      if (p.exp != 'long') ('Build', '${p.exp == 'new' ? 'Workouts 7 to 24' : 'The first 18 workouts'}. ${p.mins <= 30 ? 'Two' : 'Three'} sets, and the weight goes up when you hit all your reps.'),
      ('Push', '${p.exp == 'new' ? 'After workout 24' : p.exp == 'mid' ? 'After workout 18' : 'From day one'}. Sets and reps follow your goal: ${goals[p.goal]!.$1.toLowerCase()}.'),
    ];
    return _page([
      const _Top(),
      gap(14),
      _title(context, later ? 'Your first week' : 'Your week'),
      gap(18),
      Row(
        children: [
          for (final (i, d) in w.days.indexed) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: Press(
                label: '${longDate(d.date)}, ${d.done.isNotEmpty ? 'done' : d.type == null ? 'rest' : sessionTypes[d.type]}',
                selected: d == sel,
                onTap: () => setState(() => _day = d.date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 84,
                  decoration: BoxDecoration(color: d == sel ? context.tone.ink : context.tone.card, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(dayNames[i], style: context.small.copyWith(fontSize: 13, color: d == sel ? context.tone.bg : null)),
                      gap(5),
                      // A training day is a plate, a done one is filled.
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: d.done.isNotEmpty ? accent : null, border: d.type != null || d.done.isNotEmpty ? Border.all(color: accent, width: 3) : null),
                        child: d.done.isNotEmpty
                            ? const Icon(Icons.check_rounded, size: 20, color: onAccent)
                            : Text('${int.parse(d.date.substring(8))}', style: context.h3.copyWith(fontSize: 15, color: d == sel ? context.tone.bg : null)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      h2(context, sel.done.isNotEmpty ? 'Done on ${weekday(sel.date)}' : k?.title ?? 'Rest day'),
      if (sel.done.isNotEmpty)
        Rows([for (final s in sel.done) _sessionRow(context, s)])
      else if (k == null)
        Text('Rest is part of the plan. A walk is always fine.', style: context.soft)
      else ...[
        Text('About ${c.minutes(k)} minutes with warm-up. Weights are your next suggestion.', style: context.soft),
        gap(12),
        k.items.isNotEmpty ? WorkoutList(k) : Rows([RowItem('${k.cardio} minutes, easy', sub: 'You should be able to talk', lead: MovePic(p.gear == 'gym' ? 'bike' : 'march'), onTap: () => go(context, const CardioPage()))]),
      ],
      gap(18),
      Rows([RowItem('Your 12 weeks', sub: 'Every week ahead, and what it does for each muscle', onTap: () => go(context, const ProgramPage()))]),
      h2(context, 'How your plan grows'),
      NumberedSteps([for (final (a, b) in phases) (a == ph.name ? '$a, you are here' : a, b)], on: phases.indexWhere((x) => x.$1 == ph.name)),
      if (ph.to != null) ...[Progress((n - ph.from) / (ph.to! - ph.from)), gap(8), Text('${plural(ph.to! - n, 'workout')} until the next phase', style: context.small)],
      gap(24),
      Note(title: 'Missed a day?', body: 'Do the next workout when you can. The plan counts workouts, not dates, so you never fall behind.', link: 'Change my days, equipment or focus', onLink: () => openForm(context, edit: p)),
    ]);
  }
}

// ---------- Bag ----------
class Bag extends StatefulWidget {
  const Bag({super.key});
  @override
  State<Bag> createState() => _BagState();
}

class _BagState extends State<Bag> {
  BagShow? _show;
  @override
  Widget build(BuildContext context) {
    Watch.on(context);
    final p = app.me, its = [for (final k in kitItems) if (k['if'] == null || k['if'] == p.sex || p.sex == 'x') k];
    List<Map<String, dynamic>> tier(String t) => [for (final k in its) if (k['tier'] == t) k];
    final need = tier('need'), have = {for (final k in need) if (p.kit[k['id']] == true) k['id'] as String}, left = [for (final k in need) if (!have.contains(k['id'])) k];
    int sum(int i) => left.fold(0, (s, k) => s + (k['eur'] as List)[i] as int);
    _show?.have = have;
    Widget row(Map<String, dynamic> k) {
      final e = k['eur'] as List;
      return RowItem(k['n'], sub: k['why'], checked: p.kit[k['id']] ?? false, end: e[0] == 0 ? 'up to €${e[1]}' : '€${e[0]} to ${e[1]}', onTap: () => app.toggleKit(k['id']));
    }

    // The bag stays in sight while the list scrolls, so you see things jump in.
    return Column(children: [
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _Top('${have.length} of ${need.length} ready')),
      SizedBox(
        height: (MediaQuery.sizeOf(context).height * .27).clamp(170, 270),
        child: ShowView(() => _show = BagShow([for (final k in need) k['id']], have), key: ValueKey(need.length), label: 'A gym bag with ${have.length} of ${need.length} things in it'),
      ),
      Expanded(child: _page([
      _title(context, left.isEmpty ? 'Your bag is ready' : 'Still to buy: about €${sum(0)} to €${sum(1)}'),
      gap(8),
      Text(left.isEmpty ? 'You have everything you need for day one.' : 'Tick what you already own and it jumps into the bag. Most people have half of this at home.', style: context.body),
      h2(context, 'You need these'),
      Rows([for (final k in need) row(k)]),
      h2(context, 'Maybe later'),
      Text('Wait at least a month.', style: context.soft),
      gap(10),
      Rows([for (final k in tier('later')) row(k)]),
      h2(context, 'Save your money'),
      Rows([for (final k in tier('skip')) RowItem(k['n'], sub: k['why'])]),
      h2(context, 'Before you sign with a gym, ask'),
      Rows([for (final (i, q) in askBefore.indexed) RowItem(q, titleStyle: context.body, checked: p.ticks['ask$i'] ?? false, onTap: () => app.toggleTick('ask$i'))]),
      gap(16),
      Text('Prices are rough estimates for shops in Germany, not live prices.', style: context.small),
    ]))]);
  }
}

// ---------- Learn ----------
class Learn extends StatelessWidget {
  const Learn({super.key});
  @override
  Widget build(BuildContext context) {
    Watch.on(context);
    return _page([
    const _Top(),
    gap(14),
    _title(context, 'Learn'),
    gap(16),
    Press(
      label: 'Search',
      onTap: () => go(context, const SearchPage()),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [Icon(Icons.search_rounded, color: context.tone.soft), const SizedBox(width: 10), Text('Exercise, muscle or question', style: context.soft)]),
      ),
    ),
    gap(12),
    if (app.me.gear == 'gym') ...[Press(
      onTap: () => go(context, const DayOnePage()),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(22)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text('Walk through your first day', style: context.h2.copyWith(color: onAccent, fontSize: 21)), gap(6), Text('A 3D gym, from the front desk to the way out', style: context.body.copyWith(color: onAccent))],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: onAccent, size: 28),
          ],
        ),
      ),
    ),
    gap(12)],
    Rows([
      RowItem('Your muscles', sub: 'Tap a muscle on the 3D figure, get exercises for it', onTap: () => go(context, const BodyPage())),
      RowItem('All ${exercises.length} exercises', sub: 'At home, with dumbbells or in the gym', onTap: () => go(context, const SearchPage())),
      RowItem('Reading shelf', sub: '${shelf.length} good guides, free to read', onTap: () => go(context, const ShelfPage())),
      RowItem('Questions', sub: 'Short answers to what people ask first', onTap: () => go(context, const QuestionsPage())),
      RowItem(app.me.gear == 'gym' ? 'Cardio machines' : 'Cardio without machines', sub: app.me.gear == 'gym' ? 'Treadmill, bike and cross trainer' : 'Walking, stairs and marching', onTap: () => go(context, const CardioPage())),
      RowItem('Food and drink', sub: 'What to eat for your goal', onTap: () => go(context, const LearnPage('food'))),
      for (final l in learnPages) RowItem(l['t'], sub: l['d'], onTap: () => go(context, LearnPage(l['id']))),
    ]),
    h2(context, 'Where the advice comes from'),
    Text("Training frequency and sets follow these public guidelines. First weights are the app's own cautious guess. This app does not replace a doctor or a trainer.", style: context.soft),
    gap(6),
    for (final s in sources) LinkText(s[0], () => Bridge.open(s[1])),
    gap(16),
    Text('How hard an exercise works each muscle follows the usual role of that muscle. It is not a measurement. The 3D muscles and bones: BodyParts3D, © The Database Center for Life Science, licensed under CC Attribution 4.0 International. Modified by open-anatomy-3d (CC BY 4.0), then changed and made to move for this app. The 3D bodies are shaped from the free MakeHuman base mesh (CC0). Studio light: Poly Haven (CC0).', style: context.small),
    gap(6),
    for (final s in anatomySources) LinkText(s[0], () => Bridge.open(s[1])),
  ]);
  }
}

// ---------- Me ----------
class Me extends StatefulWidget {
  const Me({super.key});
  @override
  State<Me> createState() => _MeState();
}

class _MeState extends State<Me> {
  bool _all = false;
  @override
  Widget build(BuildContext context) {
    Watch.on(context);
    final p = app.me, ss = app.sessions, ws = app.weights, mins = ss.fold(0, (s, x) => s + x.mins), streak = c.streak(ss, app.today), moved = c.volume(ss, app.today);
    final best = [
      for (final id in exercises.keys.where((id) => unitOf(id) == 'kg'))
        if (c.past(ss, id) case final h when h.isNotEmpty) (id, c.topWeight(h.first.e), h.map((x) => c.topWeight(x.e)).reduce(math.max)),
    ];
    return _page([
      const _Top(),
      gap(14),
      _title(context, p.name),
      gap(6),
      Text('${goals[p.goal]!.$1}${p.goal == 'lose' && p.target != null ? ' to ${kg(p.target!)} kg' : ''}, ${p.days.map((d) => dayNames[d]).join(', ')}', style: context.soft),
      gap(18),
      Row(
        children: [
          Expanded(child: BigNumber('${ss.length}', ss.length == 1 ? 'workout' : 'workouts')),
          const SizedBox(width: 10),
          Expanded(child: BigNumber('$streak', streak == 1 ? 'week in a row' : 'weeks in a row')),
        ],
      ),
      gap(10),
      Row(
        children: [
          Expanded(child: BigNumber('${mins < 600 ? mins : (mins / 60).round()}', mins < 600 ? (mins == 1 ? 'minute' : 'minutes') : 'hours')),
          const SizedBox(width: 10),
          Expanded(child: BigNumber('${pounds ? (moved * 2.2046).round() : moved.round()} $massUnit', 'lifted this week')),
        ],
      ),
      gap(10),
      _Weeks(c.weekCounts(ss, app.today), p.days.length),
      gap(12),
      Btn('Edit my data and goal', () => openForm(context, edit: p), kind: Kind.line),
      h2(context, 'Body weight'),
      if (ws.length > 1) LineChart([for (final w in ws) (w.date, w.kg)], target: p.goal == 'lose' ? p.target : null, label: 'Body weight from ${kg(ws.first.kg)} to ${kg(ws.last.kg)} kilograms') else Text('Log your weight once a week. After two entries you see a line here, and after two weeks the guide uses it.', style: context.soft),
      gap(14),
      Btn('Log weight', () => askWeight(context)),
      h2(context, 'Your weights'),
      if (best.isEmpty)
        Text('After your first workout, your best weight for each exercise shows here.', style: context.soft)
      else
        Rows([for (final (id, a, b) in best) RowItem(nameOf(id), sub: b > a ? 'Up from ${mass(a)} $massUnit' : 'First weight', lead: MovePic(id), end: '${mass(b)} $massUnit', onTap: () => go(context, ExercisePage(id)))]),
      if (ss.isNotEmpty) ...[
        h2(context, 'Past workouts'),
        Rows([for (final s in ss.reversed.take(_all ? ss.length : 6)) _sessionRow(context, s)]),
        if (ss.length > 6 && !_all) LinkText('Show all ${ss.length}', () => setState(() => _all = true)),
      ],
      gap(14),
      Btn('Add a past workout', () => go(context, const PastPage()), kind: Kind.line),
      h2(context, 'Lifting weights in'),
      Row(children: [
        for (final (lb, t) in const [(false, 'Kilograms'), (true, 'Pounds')]) ...[if (lb) const SizedBox(width: 10), Expanded(child: Choice(t, p.lb == lb, () => app.usePounds(lb), wide: true))],
      ]),
      h2(context, 'People and backup'),
      Rows([
        if (Bridge.offer) RowItem('Add to home screen', sub: 'Opens like an app, also without internet', onTap: () => askInstall(context)),
        RowItem('Switch or add a person', sub: plural(app.profiles.length, 'profile'), onTap: () => askPeople(context)),
        RowItem('Backup', sub: 'Saved on this phone only', onTap: () => askBackup(context)),
        RowItem('Delete this profile', sub: 'Removes the plan, workouts and weights', onTap: () => askDelete(context, title: 'Delete ${p.name}?', body: 'This removes the plan, ${plural(ss.length, 'workout')} and ${ws.length} weight ${ws.length == 1 ? 'entry' : 'entries'}. You cannot undo this.', yes: 'Delete profile', onYes: app.deleteProfile)),
      ]),
    ]);
  }
}

/// The last 12 weeks, one plate stack each.
class _Weeks extends StatelessWidget {
  const _Weeks(this.counts, this.goal);
  final List<int> counts;
  final int goal;
  @override
  Widget build(BuildContext context) {
    final top = counts.fold(goal, math.max).clamp(1, 7);
    return Semantics(
      image: true,
      label: 'Workouts in the last 12 weeks: ${counts.join(', ')}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, n) in counts.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      children: [
                        for (var k = top; k > 0; k--)
                          Container(margin: const EdgeInsets.only(top: 3), height: 9, decoration: BoxDecoration(color: k <= n ? accent : context.tone.line, borderRadius: BorderRadius.circular(4))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            gap(10),
            Row(children: [Expanded(child: Text('Last 12 weeks', style: context.small)), Text('This week', style: context.small)]),
          ],
        ),
      ),
    );
  }
}

// ---------- Welcome ----------
class Welcome extends StatelessWidget {
  const Welcome({super.key});
  @override
  Widget build(BuildContext context) {
    Watch.on(context);
    final offer = Bridge.offer;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('First Rep', style: context.h3),
                      gap(12),
                      Semantics(header: true, child: Text('Your first day of training, sorted', style: context.h1.copyWith(fontSize: 40))),
                      gap(10),
                      Text('At the gym or at home: what to pack, what to do, and 80 exercises in 3D.', style: context.body.copyWith(fontSize: 17)),
                      _Wide(math.max(210, box.maxHeight - (offer ? 480 : 430)), const MoveStage('goblet', height: double.infinity, slider: false, controls: false).fill()),
                      if (offer) ...[
                        Btn('Add to home screen', () => askInstall(context)),
                        gap(10),
                        Btn('Make my plan here', () => openForm(context), kind: Kind.line),
                        Center(child: LinkText('I have a backup', () => askRestore(context))),
                      ] else ...[
                        Btn('Make my plan', () => openForm(context)),
                        gap(10),
                        Btn('I have a backup', () => askRestore(context), kind: Kind.line),
                        gap(10),
                      ],
                      Text(offer ? 'Add it to your home screen first, then make your plan there. It opens like an app and works without internet.' : 'Takes two minutes. Your data stays on this phone.', textAlign: TextAlign.center, style: context.small),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension on MoveStage {
  /// Without the slider the stage can take the height it is given.
  Widget fill() => LayoutBuilder(builder: (_, b) => MoveStage(id, height: b.maxHeight, slider: false, controls: false));
}
