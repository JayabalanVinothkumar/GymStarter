/// The coaching rules. Pure functions, no widgets.
/// test/parity_test.dart checks them against answers recorded from the first web version.
library;

import 'dart:math' as math;

import 'data.dart';
import 'models.dart';
import 'muscles.dart';

// ---------- dates, always local, as yyyy-mm-dd ----------
String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime dayOf(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2], 12);
}

int diff(String a, String b) => (dayOf(b).difference(dayOf(a)).inMinutes / 1440).round();
String addDays(String s, int n) {
  final d = dayOf(s);
  return ymd(DateTime(d.year, d.month, d.day + n, 12));
}

/// 0 is Monday.
int dow(String s) => dayOf(s).weekday - 1;
String monday(String s) => addDays(s, -dow(s));

double bmi(double kg, double cm) => kg / math.pow(cm / 100, 2);
int minHealthy(double cm) => (18.5 * math.pow(cm / 100, 2)).ceil();

// ---------- profile checks ----------
bool needsDoctor(Profile p) => p.health && !p.cleared;
bool isMinor(Profile p) => p.age < 18;

/// What to say about the chosen goal before the plan is made.
({String? block, String? note}) goalCheck({
  required String goal,
  required double age,
  required double height,
  required double weight,
  double? target,
}) {
  final b = bmi(weight, height);
  if (goal == 'lose') {
    if (age < 18) {
      return (
        block:
            'Under 18, this app does not set weight-loss goals. Pick "Get fitter" and talk to a parent and a doctor about weight.',
        note: null,
      );
    }
    if (b < 18.5) {
      return (
        block:
            'Your weight is already below the healthy range for your height, so losing more is not a safe goal. Pick another goal and talk to a doctor about your weight.',
        note: null,
      );
    }
    if (target != null && target > 0) {
      if (target < minHealthy(height)) {
        return (
          block:
              'That target is below the healthy range for your height. The lowest target you can set is ${minHealthy(height)} kg.',
          note: null,
        );
      }
      if (target >= weight) {
        return (block: 'Your target weight needs to be lower than your current weight for this goal.', note: null);
      }
    }
    if (b < 22) {
      return (
        block: null,
        note:
            'You are already in the healthy range. Building muscle may change how you look and feel more than losing weight.',
      );
    }
  }
  return (block: null, note: null);
}

// ---------- phases ----------
List<Session> lifts(List<Session> ss) => ss.where((s) => s.type != 'cardio').toList();

typedef Phase = ({String id, String name, int from, int? to});

Phase phase(int n) => n < 6
    ? (id: 'learn', name: 'Learn', from: 0, to: 6)
    : n < 24
    ? (id: 'build', name: 'Build', from: 6, to: 24)
    : (id: 'push', name: 'Push', from: 24, to: null);

/// Lifting workouts someone has behind them, with a head start for those who trained before.
int doneFor(Profile p, int n) => n + const {'new': 0, 'mid': 6, 'long': 24}[p.exp]!;
Phase phaseFor(Profile p, int n) => phase(doneFor(p, n));

/// Session type for each chosen weekday, in week order.
List<String> slots(Profile p, Phase ph) {
  final n = p.days.length;
  if (needsDoctor(p)) return List.filled(n, 'cardio');
  if (ph.id == 'learn') {
    return const {
      1: ['full'],
      2: ['full', 'full'],
      3: ['full', 'full', 'full'],
      4: ['full', 'full', 'cardio', 'full'],
      5: ['full', 'cardio', 'full', 'cardio', 'full'],
    }[n]!;
  }
  return const {
    1: ['full'],
    2: ['full', 'full'],
    3: ['full', 'full', 'full'],
    4: ['upper', 'lower', 'upper', 'lower'],
    5: ['upper', 'lower', 'cardio', 'upper', 'lower'],
  }[n]!;
}

String? typeOn(Profile p, Phase ph, String date) {
  final i = (p.days.toList()..sort()).indexOf(dow(date));
  return i < 0 ? null : slots(p, ph)[i];
}

// ---------- exercise choice ----------
const _slot = {
  'quad': ['legpress', 'goblet', 'stepup', 'bridge'],
  'quad2': ['goblet', 'legpress', 'stepup', 'bridge'],
  'hinge': ['rdl', 'bridge', 'legcurl'],
  'ham': ['legcurl', 'bridge'],
  'glute': ['bridge', 'legcurl'],
  'push': ['chestpress', 'pushup'],
  'vpush': ['shoulderpress', 'facepull'],
  'hpull': ['row', 'latpull'],
  'vpull': ['latpull', 'row'],
  'rear': ['facepull'],
  'bi': ['curl', 'facepull'],
  'tri': ['pushdown'],
  'core': ['deadbug', 'plank'],
  'core2': ['plank', 'deadbug'],
  'calf': ['calf'],
  'bal': ['balance'],
};

/// Without equipment.
const _slotNone = {
  'quad': ['squat', 'splitsquat', 'bridge'],
  'quad2': ['lunge', 'stepup', 'onelegbridge'],
  'hinge': ['goodmorning', 'onelegbridge'],
  'ham': ['onelegbridge', 'bridge'],
  'glute': ['bridge', 'onelegbridge'],
  'push': ['pushup', 'kneepushup', 'floorpushup'],
  'vpush': ['pike', 'pronepull'],
  'hpull': ['pronepull', 'birddog'],
  'vpull': ['pronepull', 'superman', 'birddog'],
  'rear': ['pronepull', 'birddog'],
  'bi': ['birddog', 'reversecrunch'],
  'tri': ['dip', 'climber', 'reversecrunch'],
  'core': ['deadbug', 'plank'],
  'core2': ['plank', 'deadbug'],
  'calf': ['calf'],
  'bal': ['balance'],
};

/// With dumbbells, no bench needed.
const _slotBells = {
  'quad': ['goblet', 'dblunge', 'squat', 'dbthrust', 'bridge'],
  'quad2': ['dblunge', 'sumo', 'dbstepup', 'dbthrust', 'bridge'],
  'hinge': ['rdl', 'dbthrust', 'bridge'],
  'ham': ['onelegbridge', 'bridge'],
  'glute': ['dbthrust', 'bridge'],
  'push': ['floorpress', 'pushup'],
  'vpush': ['dbshoulder', 'reversefly', 'shrug'],
  'hpull': ['dbrow', 'reversefly', 'pronepull'],
  'vpull': ['dbrow', 'pullover', 'pronepull'],
  'rear': ['reversefly', 'pronepull'],
  'bi': ['curl', 'hammer'],
  'tri': ['overhead', 'kickback', 'dip'],
  'core': ['deadbug', 'plank'],
  'core2': ['plank', 'deadbug'],
  'calf': ['dbcalf', 'calf'],
  'bal': ['balance'],
};

/// In a gym, for people who trained before. What is missing here comes from the first list.
const _slotBar = {
  'quad': ['bbsquat', 'legpress', 'goblet', 'stepup', 'bridge'],
  'quad2': ['legpress', 'legext', 'bulgarian', 'abductor'],
  'hinge': ['rdl', 'pullthrough', 'hipthrust'],
  'glute': ['hipthrust', 'bridge'],
  'push': ['bbbench', 'chestpress', 'pushup'],
  'vpush': ['dbshoulder', 'facepull'],
  'hpull': ['bbrow', 'row'],
  'calf': ['seatedcalf', 'calf'],
};

List<String> _options(Profile p, String slot) => switch (p.gear) {
  'none' => _slotNone[slot]!,
  'db' => _slotBells[slot]!,
  _ => (p.exp == 'new' ? null : _slotBar[slot]) ?? _slot[slot]!,
};

/// What gets extra work first when someone wants more for one half of the body.
const _extra = {'lower': ['glute', 'hinge', 'quad2'], 'upper': ['push', 'hpull', 'vpush']};
const _halves = {
  'lower': {'quads', 'hams', 'glutes', 'adductors', 'calves'},
  'upper': {'chest', 'front', 'side', 'rear', 'biceps', 'triceps', 'upperback', 'lats'},
};
bool _inFocus(Profile p, String id) => p.focus != 'even' && workOf(id).any((m) => m.$2 == 3 && _halves[p.focus]!.contains(m.$1));

const _days = {
  'learn': {
    'A': ['quad', 'push', 'hpull', 'core', 'ham', 'bi', 'calf'],
    'B': ['vpull', 'quad', 'push', 'glute', 'core2', 'vpush', 'tri'],
  },
  'full': {
    'A': ['quad', 'push', 'hpull', 'hinge', 'core', 'bi', 'calf'],
    'B': ['vpull', 'quad2', 'push', 'ham', 'core2', 'vpush', 'tri'],
  },
  'upper': {
    'A': ['push', 'hpull', 'vpush', 'vpull', 'tri', 'bi', 'rear'],
    'B': ['vpull', 'push', 'hpull', 'vpush', 'bi', 'tri', 'rear'],
  },
  'lower': {
    'A': ['quad', 'hinge', 'core', 'ham', 'calf', 'quad2', 'glute'],
    'B': ['quad2', 'ham', 'core2', 'glute', 'calf', 'quad', 'hinge'],
  },
};

bool allowed(Profile p, String id) => !(exercises[id]!['avoid'] as List).any(p.limits.contains);

/// The exercise of the plan that [id] stands in for, or [id] itself.
String baseOf(Profile p, String id) => p.swaps.entries.where((e) => e.value == id).firstOrNull?.key ?? id;

/// Exercises that can stand in for [id]: the hand-picked ones, then others for the same main muscle.
List<String> swapsFor(Profile p, String id) {
  final mine = {for (final (m, l) in workOf(id)) if (l == 3) m};
  int shared(String x) => workOf(x).where((m) => m.$2 == 3 && mine.contains(m.$1)).length;
  final near = [for (final x in exercises.keys) if (shared(x) > 0) x]..sort((a, b) => shared(b) != shared(a) ? shared(b) - shared(a) : exercises.keys.toList().indexOf(a) - exercises.keys.toList().indexOf(b));
  return {...(exercises[id]!['alt'] as List? ?? const []).cast<String>(), ...near}
      .where((x) => x != id && allowed(p, x) && hasGear(p.gear, x) && !(exercises[x]!['min'] != null && p.exp == 'new'))
      .take(7)
      .toList();
}

/// Minutes of cardio after lifting.
int cardioMin(Profile p) {
  final more = p.goal == 'lose' || p.goal == 'fit';
  return p.mins <= 30
      ? 0
      : p.mins <= 45
      ? (more ? 10 : 0)
      : more
      ? 15
      : 5;
}

int _count(Profile p) {
  var n = p.mins <= 30
      ? 4
      : p.mins <= 45
      ? 5
      : 7;
  if (cardioMin(p) >= 10) n = math.max(4, n - 1);
  return n;
}

List<int> _reps(Profile p, Phase ph, Map<String, dynamic> ex) {
  if (ex['reps'] != null) return (ex['reps'] as List).cast<int>();
  if (ph.id == 'learn') return [10, 12];
  if (p.age >= 65 || p.age < 18) return [10, 12];
  if (p.goal == 'fit') return [12, 15];
  if (p.goal == 'strong' && ex['big'] != null && ex['unit'] == 'kg') return ph.id == 'push' ? [5, 6] : [6, 8];
  return [8, 12];
}

int _setsFor(Profile p, Phase ph) => ph.id == 'learn' || p.mins <= 30 ? 2 : 3;

/// The full workout for a session type. [feel] is good, tired, sore or null.
/// [ph] and [turn] plan ahead: the phase then, and how many workouts of this type come before it.
Workout workout(Profile p, List<Session> sessions, String type, String? feel, String today, {Phase? ph, int? turn}) {
  final l = lifts(sessions);
  ph ??= phaseFor(p, l.length);
  if (type == 'cardio') {
    return Workout(
      type: type,
      title: 'Easy cardio',
      items: [],
      cardio: needsDoctor(p) ? 20 : math.min(40, math.max(20, p.mins - 10)),
      warm: 3,
    );
  }
  final variant = (turn ?? l.where((s) => s.type == type).length).isOdd ? 'B' : 'A';
  final list = [..._days[type == 'full' && ph.id == 'learn' ? 'learn' : type]![variant]!];
  if (type == 'full' && p.focus != 'even') {
    // One more exercise for the chosen half, near the start.
    final add = _extra[p.focus]!.where((s) => !list.take(3).contains(s)).firstOrNull;
    if (add != null) {
      list
        ..remove(add)
        ..insert(2, add);
    }
  }
  if (p.age >= 65) list.insert(3, 'bal');
  final ids = <String>[];
  for (final s in list) {
    if (ids.length >= _count(p)) break;
    String? id;
    for (final x in _options(p, s)) {
      if (allowed(p, x) && !ids.contains(x)) {
        id = x;
        break;
      }
    }
    final sw = id == null ? null : p.swaps[id];
    if (sw != null && exercises.containsKey(sw) && allowed(p, sw) && hasGear(p.gear, sw) && !ids.contains(sw)) id = sw;
    if (id != null) ids.add(id);
  }
  if (p.gear != 'gym' || p.exp != 'new') {
    // Little equipment and a sore spot can leave a short list. Fill it with what still fits.
    for (final id in exercises.keys) {
      if (ids.length >= math.min(4, _count(p))) break;
      final main = [for (final (m, l) in workOf(id)) if (l == 3) m];
      final half = type == 'full' || main.any((m) => _halves[type]!.contains(m) || const {'abs', 'lowerback'}.contains(m));
      if (half && allowed(p, id) && hasGear(p.gear, id) && !ids.contains(id) && id != 'balance') ids.add(id);
    }
  }
  final tired = feel == 'tired' || feel == 'sore';
  final items = [
    for (final id in ids)
      () {
        final ex = exercises[id]!, r = _reps(p, ph!, ex), big = ex['big'] != null;
        return WorkoutItem(
          id: id,
          sets: math.max(tired ? 1 : 2, _setsFor(p, ph) - (tired ? 1 : 0)) + (!tired && _inFocus(p, id) ? 1 : 0),
          reps: r,
          rest: p.goal == 'strong' && big && ph.id != 'learn'
              ? 150
              : big
              ? 90
              : 60,
          load: loadFor(p, sessions, id, r, today, tired: tired),
        );
      }(),
  ];
  final w = Workout(
    type: type,
    title: '${const {'full': 'Full body', 'upper': 'Upper body', 'lower': 'Lower body'}[type]} $variant',
    items: items,
    cardio: tired ? 0 : cardioMin(p),
    warm: 5,
  );
  while (items.length > 3 && minutes(w) > p.mins + 5) {
    items.removeLast(); // keep the promise on time
  }
  return w;
}

int minutes(Workout w) {
  final t = w.items.fold<num>(0, (s, i) => s + i.sets * (40 + i.rest) + 60) / 60;
  return ((w.warm + t + w.cardio + 3) / 5).round() * 5;
}

// ---------- weights ----------
double _round(double w, double step, double low) => math.max(low, (w / step).round() * step);

/// The lightest weight there is, such as the empty bar.
double lightest(Map<String, dynamic> ex) => ((ex['min'] ?? ex['step']) as num).toDouble();

double firstWeight(Profile p, Map<String, dynamic> ex) {
  var f = (ex['start'] as num).toDouble();
  final step = (ex['step'] as num).toDouble();
  if (p.sex == 'f') {
    f *= .7;
  } else if (p.sex != 'm') {
    f *= .82;
  }
  if (p.age >= 60 || p.age < 18) {
    f *= .75;
  } else if (p.age >= 45) {
    f *= .9;
  }
  if (p.active == 'low') f *= .85;
  f *= const {'new': 1.0, 'mid': 1.2, 'long': 1.4}[p.exp]!;
  final kg = math.min(p.weight, 25 * math.pow(p.height / 100, 2)); // do not scale up with extra body weight
  return math.max(lightest(ex), (kg * f / step).floor() * step);
}

/// Earlier sessions with this exercise, oldest first.
List<({Session s, SessionExercise e})> past(List<Session> sessions, String id) => [
  for (final s in sessions.toList()..sort((a, b) => a.at.compareTo(b.at)))
    for (final e in s.ex.where((e) => e.id == id).take(1))
      if (e.sets.isNotEmpty) (s: s, e: e),
];

double topWeight(SessionExercise e) => e.sets.map((s) => s.w).reduce(math.max);

/// Next target for one exercise, with the reason in plain words.
Load loadFor(Profile p, List<Session> sessions, String id, List<int> r, String today, {bool tired = false}) {
  final ex = exercises[id]!, unit = ex['unit'], h = past(sessions, id);
  if (h.isEmpty) {
    if (unit == 'kg') {
      final n = math.max(8, r[0]);
      return Load(firstWeight(p, ex), n, 'first', 'A light first guess. If $n reps feel heavy, go down.');
    }
    return Load(
      0,
      r[0],
      'first',
      unit == 'sec' ? 'Stop as soon as your form slips.' : 'Your own body weight is enough.',
    );
  }
  final last = h.last, w = topWeight(last.e), lo = last.e.sets.map((s) => s.r).reduce(math.min), eff = last.e.eff;
  final prev = h.length > 1 ? h[h.length - 2] : null, gap = diff(last.s.date, today);
  if (unit != 'kg') {
    final inc = unit == 'sec' ? 5 : 1;
    if (last.e.pain) {
      return Load(0, math.max(inc, (lo * .6).round()), 'down', 'It hurt last time. Do less, or swap it.');
    }
    if (gap > 10) return Load(0, r[0], 'down', 'It has been $gap days. Ease back in.');
    if (tired || eff == 'hard') return Load(0, math.max(inc, lo), 'same', 'Match last time, no more.');
    final n = math.min(r[1], lo + inc);
    return Load(
      0,
      math.max(inc, n),
      n > lo ? 'up' : 'same',
      n > lo
          ? 'A little more than last time.'
          : ex['harder'] != null && allowed(p, ex['harder']) && hasGear(p.gear, ex['harder'])
          ? 'Top of the range. Ready for the next step: ${exercises[ex['harder']]!['n'].toLowerCase()}. Swap it in below.'
          : 'Top of the range. Slow each rep down to make it harder.',
    );
  }
  final step = (ex['step'] as num).toDouble();
  final low = lightest(ex);
  Load at(double x, String k, String why) => Load(_round(x, step, low), r[0], k, why);
  if (last.e.pain) return at(w * .8, 'down', 'It hurt last time. Go much lighter, or swap it.');
  if (gap > 21) return at(w * .8, 'down', 'It has been $gap days. Start about 20% lighter.');
  if (gap > 10) return at(w * .9, 'down', 'It has been $gap days. Start a bit lighter.');
  if (tired) return at(w, 'same', 'Same weight today, one set fewer.');
  if (lo >= r[1] && eff != 'hard') {
    final jump = eff == 'easy' && w >= step * 4 ? 2 : 1;
    return Load(w + step * jump, r[0], 'up', 'You did $lo reps in every set. Time for more weight.');
  }
  if (eff == 'hard' && (lo < r[0] || (prev != null && prev.e.eff == 'hard' && topWeight(prev.e) >= w))) {
    final d = math.min(w - step, _round(w * .9, step, low));
    return d >= low
        ? Load(d, r[0], 'down', 'Last time was too hard. Lighter, with clean reps.')
        : at(w, 'same', 'Lightest setting. Do fewer reps if you need to.');
  }
  final n = math.min(r[1], math.max(r[0], lo + 1));
  return Load(w, n, 'same', 'Same weight. Try for $n reps.');
}

// ---------- food ----------
/// Daily targets, or [off] with the reason where numbers are not appropriate.
({String? off, int kcal, int burn, int proteinLo, int proteinHi}) food(Profile p) {
  ({String? off, int kcal, int burn, int proteinLo, int proteinHi}) no(String why) =>
      (off: why, kcal: 0, burn: 0, proteinLo: 0, proteinHi: 0);
  if (isMinor(p)) {
    return no('Under 18, regular meals matter more than numbers. Eat enough, and include protein in each meal.');
  }
  if (p.health) {
    return no(
      'Because of your health answer, ask your doctor or a dietitian for your numbers. The meal ideas below are general.',
    );
  }
  final b = bmi(p.weight, p.height);
  if (b < 18.5) {
    return no(
      'Your weight is below the healthy range for your height. A doctor or dietitian can help you gain it safely.',
    );
  }
  final base = 10 * p.weight + 6.25 * p.height - 5 * p.age;
  final bmr = base + const {'m': 5, 'f': -161, 'x': -78}[p.sex]!;
  final burn = bmr * const {'low': 1.35, 'mid': 1.5, 'high': 1.7}[p.active]!;
  var k = burn;
  if (p.goal == 'lose') {
    final floor = const {'m': 1500.0, 'f': 1200.0, 'x': 1350.0}[p.sex]!;
    k = [bmr, floor, burn - math.min(450, burn * .18)].reduce((a, b) => math.max(a, b));
  }
  if (p.goal == 'muscle') k = burn + 200;
  final ref = b > 27 ? 25 * math.pow(p.height / 100, 2) : p.weight;
  int r5(num x) => (x / 5).round() * 5;
  int r50(num x) => (x / 50).round() * 50;
  return (off: null, kcal: r50(k), burn: r50(burn), proteinLo: r5(ref * 1.2), proteinHi: r5(ref * 1.6));
}

// ---------- body-weight trend ----------
/// Percent of body weight per week over the last 4 weeks, or null if there is not enough data.
double? trend(List<Weight> ws, String today) {
  final x = [
    for (final w in ws)
      if (diff(w.date, today) case final d when d >= 0 && d <= 28) (-d.toDouble(), w.kg),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  if (x.length < 3 || x.last.$1 - x.first.$1 < 14) return null;
  final n = x.length, mx = x.fold(0.0, (s, v) => s + v.$1) / n, my = x.fold(0.0, (s, v) => s + v.$2) / n;
  final m =
      x.fold(0.0, (s, v) => s + (v.$1 - mx) * (v.$2 - my)) / x.fold(0.0, (s, v) => s + math.pow(v.$1 - mx, 2));
  return m * 7 / my * 100;
}

// ---------- week ----------
typedef WeekDay = ({String date, String? type, List<Session> done, bool past, bool today});

({List<WeekDay> days, int done, int goal}) week(Profile p, List<Session> sessions, String today, [String? show]) {
  final m = monday(show ?? today), ph = phaseFor(p, lifts(sessions).length);
  return (
    days: [
      for (var i = 0; i < 7; i++)
        () {
          final date = addDays(m, i);
          return (
            date: date,
            type: date.compareTo(p.start) < 0 ? null : typeOn(p, ph, date),
            done: sessions.where((s) => s.date == date).toList(),
            past: date.compareTo(today) < 0,
            today: date == today,
          );
        }(),
    ],
    done: sessions.where((s) => s.date.compareTo(m) >= 0 && s.date.compareTo(addDays(m, 6)) <= 0).length,
    goal: p.days.length,
  );
}

/// Next planned training date from [today] on.
({String date, String type})? next(Profile p, List<Session> sessions, String today) {
  final ph = phaseFor(p, lifts(sessions).length), from = p.start.compareTo(today) > 0 ? p.start : today;
  for (var i = 0; i < 8; i++) {
    final d = addDays(from, i), t = typeOn(p, ph, d);
    if (t != null && !sessions.any((s) => s.date == d)) return (date: d, type: t);
  }
  return null;
}

// ---------- the guide's messages, most important first ----------
typedef Advice = ({String title, String body, String? go});

List<Advice> advise(Profile p, List<Session> sessions, List<Weight> ws, String today) {
  final out = <Advice>[], l = lifts(sessions);
  Session? last;
  for (final s in sessions) {
    if (last == null || s.at > last.at) last = s;
  }
  void say(String t, String b, [String? go]) => out.add((title: t, body: b, go: go));
  if (needsDoctor(p)) {
    say(
      'Talk to your doctor before lifting',
      'You said a health point applies to you. Until a doctor clears you, this app only plans easy walking or cycling. When you have the OK, confirm it in your profile.',
      'edit',
    );
  }
  final pains = <String, int>{};
  for (final s in sessions.skip(math.max(0, sessions.length - 8))) {
    for (final e in s.ex.where((e) => e.pain)) {
      pains[e.id] = (pains[e.id] ?? 0) + 1;
    }
  }
  for (final k in pains.keys.where((k) => pains[k]! >= 2 && !p.swaps.containsKey(k)).take(1)) {
    say(
      '${exercises[k]!['n']} keeps hurting',
      'It hurt in two sessions. Swap it for another exercise, and have a trainer or physiotherapist look at it.',
      'swap:$k',
    );
  }
  if (last != null) {
    final g = diff(last.date, today);
    if (g > 10) {
      say(
        'Welcome back',
        'Your last workout was $g days ago. Your weights are set lower today, and they will come back quickly.',
      );
    }
  }
  if (last != null && l.length == 6 && p.exp == 'new') {
    say(
      'You finished the Learn phase',
      'You know the movements now. From here you do more sets and the weights start to climb.',
      'tab:plan',
    );
  }
  if (l.length == 24 && p.exp == 'new') {
    say(
      '24 workouts done',
      'Your plan now follows your goal fully. A good moment to have a trainer check your technique once.',
    );
  }
  final t = isMinor(p) || p.health ? null : trend(ws, today);
  final reached = p.target != null && ws.isNotEmpty && ws.last.kg <= p.target!;
  if (t != null) {
    if (t < -1) {
      say(
        'You are losing weight fast',
        'More than 1% of your body weight a week costs muscle and energy. Eat about 200 kcal more a day.',
        'learn:food',
      );
    } else if (p.goal == 'lose' && t > -.15) {
      if (!reached) {
        say(
          'Your weight is holding steady',
          'Before eating less, check drinks, oil and snacks, and add a 20-minute walk on rest days. Your strength may still be growing.',
          'learn:food',
        );
      }
    } else if (p.goal == 'muscle' && t < .05) {
      say(
        'Eat a little more to grow',
        'Your weight is not going up. Add one snack with protein a day, such as curd, eggs or a handful of nuts.',
        'learn:food',
      );
    } else if (p.goal == 'lose') {
      say('Good pace', 'You are losing about ${t.abs().toStringAsFixed(1)}% a week. That is a rate you can keep up.');
    }
  }
  if (p.goal == 'lose' && reached) {
    say(
      'You reached your target weight',
      'Change your goal to stay strong or build muscle, so your plan and food targets move with you.',
      'edit',
    );
  }
  if (l.isNotEmpty) {
    for (final id in exercises.keys.where((id) => exercises[id]!['unit'] == 'kg')) {
      final all = past(sessions, id);
      if (all.length < 4) continue;
      final h = all.sublist(all.length - 4);
      int lo(SessionExercise e) => e.sets.map((s) => s.r).reduce(math.min);
      if (h.map((x) => topWeight(x.e)).toSet().length == 1 && lo(h[3].e) <= lo(h[0].e)) {
        say(
          '${exercises[id]!['n']} has stalled',
          'Four sessions at the same level. Rest a full 2 minutes between sets, sleep well, or swap it for a few weeks.',
          'ex:$id',
        );
        break;
      }
    }
  }
  if (!isMinor(p) && sessions.isNotEmpty && (ws.isEmpty || diff(ws.last.date, today) >= 7)) {
    say('Log your weight', 'Once a week, in the morning, is enough. It lets the guide adjust your food advice.', 'weigh');
  }
  if (sessions.isNotEmpty && sessions.length < 6 && diff(last!.date, today) <= 2) {
    say(
      'Sore muscles are normal',
      'It fades after a few sessions. Walk, sleep and drink water. Sharp or joint pain is different.',
      'learn:sore',
    );
  }
  if (p.age >= 65) {
    say('Add balance', 'Your sessions include balance work. Try to do some on three days a week, also at home.');
  }
  return out;
}

// ---------- the plan, 12 weeks at a time ----------
typedef PlanWeek = ({int n, Phase phase, String note, List<Workout> workouts, int sets, Map<String, double> muscles, bool done, bool now});

/// The 12 weeks around the current one. Weeks are counted in workouts, not dates, so nobody falls behind.
List<PlanWeek> program(Profile p, List<Session> sessions, String today) {
  final n = lifts(sessions).length, out = <PlanWeek>[], turns = <String, int>{};
  var at = 0, now = -1;
  for (var w = 1; w <= 600; w++) {
    final ph = phaseFor(p, at), types = slots(p, ph), first = at, work = <Workout>[];
    for (final t in types) {
      work.add(workout(p, sessions, t, null, today, ph: ph, turn: turns[t] ?? 0));
      turns[t] = (turns[t] ?? 0) + 1;
      if (t != 'cardio') at++;
    }
    final here = now < 0 && (n < at || at == first);
    if (here) now = w;
    out.add((
      n: w,
      phase: ph,
      note: _weekNote(p, ph, w, at == first),
      workouts: work,
      sets: work.fold(0, (s, k) => s + k.items.fold(0, (s, i) => s + i.sets)),
      muscles: setsPerMuscle([for (final k in work) for (final i in k.items) (i.id, i.sets)]),
      done: now < 0,
      now: here,
    ));
    if (now > 0 && w % 12 == 0) break;
  }
  return out.sublist(math.max(0, out.length - 12));
}

String _weekNote(Profile p, Phase ph, int w, bool onlyCardio) {
  if (onlyCardio) return 'Easy cardio until your doctor clears you to lift.';
  if (ph.id == 'learn') {
    return w == 1
        ? 'Learn the moves. Stop every set with 3 to 4 good reps left.'
        : 'Same moves, cleaner reps. Small weight steps are fine.';
  }
  if (w % 4 == 0) return 'Feeling worn out? Choose "Tired" before your workouts this week. You do one set fewer and come back fresher.';
  if (ph.id == 'build') return 'Stop with 2 to 3 reps left. Add weight when every set reaches the top number.';
  return switch (p.goal) {
    'strong' => 'Fewer reps, heavier weights, longer rests on the big exercises. Keep 1 to 2 good reps in reserve.',
    'fit' => 'More reps, short rests, and your cardio at the end.',
    _ => 'Keep 1 to 2 good reps in reserve. Beat one number from last week.',
  };
}

/// How much work a muscle gets in a week. A rule of thumb from training studies, not a limit.
String zone(double sets) => sets < 4 ? 'Light' : sets < 10 ? 'Good' : sets <= 20 ? 'High' : 'Very high';

// ---------- progress ----------
/// The most someone could probably lift once, from a set of several reps (Epley's formula). Good up to about 12 reps.
double oneRep(SetLog s) => s.r <= 1 ? s.w : s.w * (1 + math.min(s.r, 15) / 30);
double bestOneRep(SessionExercise e) => e.sets.map(oneRep).reduce(math.max);

/// Weeks in a row with at least one workout. The current week counts once you trained in it.
int streak(List<Session> sessions, String today) {
  final weeks = {for (final s in sessions) monday(s.date)};
  var at = monday(today), n = 0;
  if (!weeks.contains(at)) at = addDays(at, -7);
  while (weeks.contains(at)) {
    n++;
    at = addDays(at, -7);
  }
  return n;
}

/// Workouts in each of the last [count] weeks, oldest first.
List<int> weekCounts(List<Session> sessions, String today, [int count = 12]) => [
  for (var i = count - 1; i >= 0; i--)
    () {
      final m = addDays(monday(today), -7 * i);
      return sessions.where((s) => monday(s.date) == m).length;
    }(),
];

/// Kilograms moved this week: weight times reps, with both hands where the weight is per hand.
double volume(List<Session> sessions, String today) {
  final m = monday(today);
  return [
    for (final s in sessions.where((s) => monday(s.date) == m))
      for (final e in s.ex)
        if (exercises[e.id]!['unit'] == 'kg' && exercises[e.id]!['count'] == null)
          for (final x in e.sets) x.w * x.r * (exercises[e.id]!['per'] == null ? 1 : 2),
  ].fold(0.0, (a, b) => a + b);
}
