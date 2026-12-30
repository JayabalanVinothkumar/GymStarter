/// Saved data and the workout in progress. The JSON keys match the first web version, so its data still opens.
library;

import 'coach.dart' show ymd;
import 'data.dart';

const goals = {
  'lose': ('Lose fat', 'Slow, steady loss while you keep your muscle'),
  'muscle': ('Build muscle', 'Look and feel stronger'),
  'strong': ('Get stronger', 'Lift heavier over time'),
  'fit': ('Get fitter', 'More stamina, less out of breath'),
  'health': ('Feel healthy', 'Move well, sleep better, less back trouble'),
};
const experience = {
  'new': ('New to this', 'You start light and learn the moves first'),
  'mid': ('More than 6 months', 'You skip the learning phase'),
  'long': ('More than 2 years', 'Your sets and reps follow your goal from day one'),
};
const focuses = {'even': 'Everything', 'lower': 'Glutes and legs', 'upper': 'Upper body'};
const bodyLimits = {'knee': 'Knees', 'back': 'Lower back', 'shoulder': 'Shoulders', 'wrist': 'Wrists'};
const sessionTypes = {'full': 'Full body', 'upper': 'Upper body', 'lower': 'Lower body', 'cardio': 'Easy cardio'};

typedef Json = Map<String, dynamic>;

// Never trust the types of saved data.
double _num(dynamic v, [double d = 0]) {
  final n = v is num ? v.toDouble() : v is String ? double.tryParse(v) : null;
  return n != null && n.isFinite ? n : d;
}

String _pick(dynamic v, Iterable<String> o, String d) => o.contains(v) ? v as String : d;
bool _isDate(dynamic v) => v is String && RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(v);
List _list(dynamic v) => v is List ? v : const [];
Json _obj(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : {};
Map<String, bool> _flags(dynamic v) => {for (final e in _obj(v).entries) if (e.value == true) e.key: true};

/// Whole numbers are written without a decimal point, as the first version did.
num tidy(double v) => v == v.roundToDouble() ? v.toInt() : v;

class Profile {
  Profile({
    required this.id,
    this.name = 'Me',
    this.age = 30,
    this.sex = 'x',
    this.trainer,
    this.height = 170,
    this.weight = 70,
    this.target,
    this.goal = 'health',
    this.active = 'low',
    this.days = const [0, 3],
    this.mins = 45,
    required this.start,
    this.limits = const [],
    this.health = false,
    this.cleared = false,
    this.diet = 'all',
    this.cuisine = 'both',
    this.ticks = const {},
    this.kit = const {},
    this.swaps = const {},
    this.gear = 'gym',
    this.exp = 'new',
    this.focus = 'even',
    this.lb = false,
  });

  factory Profile.from(String id, Json r) {
    final days =
        ({for (final d in _list(r['days'])) _num(d, -1).toInt()}..removeWhere((d) => d < 0 || d > 6)).toList()..sort();
    final target = _num(r['target']);
    return Profile(
      id: id,
      name: '${r['name'] ?? ''}'.isEmpty ? 'Me' : '${r['name']}'.characters24,
      age: _num(r['age'], 30),
      sex: _pick(r['sex'], ['m', 'f'], 'x'),
      trainer: r['trainer'] is String ? _pick(r['trainer'], ['m', 'f'], 'f') : null,
      height: _num(r['height'], 170),
      weight: _num(r['weight'], 70),
      target: target > 0 ? target : null,
      goal: _pick(r['goal'], goals.keys, 'health'),
      active: _pick(r['active'], ['low', 'mid', 'high'], 'low'),
      days: days.isEmpty ? [0, 3] : days.take(5).toList(),
      mins: _num(r['mins'], 45).toInt(),
      start: _isDate(r['start']) ? r['start'] : ymd(DateTime.now()),
      limits: [for (final l in _list(r['limits'])) if (bodyLimits.containsKey(l)) l as String],
      health: r['health'] == true,
      cleared: r['cleared'] == true,
      diet: _pick(r['diet'], ['all', 'egg', 'veg', 'vegan'], 'all'),
      cuisine: _pick(r['cuisine'], ['indian', 'europe', 'both'], 'both'),
      ticks: _flags(r['ticks']),
      kit: _flags(r['kit']),
      gear: _pick(r['gear'], gears.keys, 'gym'),
      exp: _pick(r['exp'], experience.keys, 'new'),
      focus: _pick(r['focus'], focuses.keys, 'even'),
      lb: r['lb'] == true,
      swaps: {
        for (final e in _obj(r['swaps']).entries)
          if (exercises.containsKey(e.key) && exercises.containsKey(e.value)) e.key: e.value as String,
      },
    );
  }

  final String id, name, sex, goal, active, start, diet, cuisine;
  /// What there is to train with, how long someone has trained, and what gets extra sets.
  final String gear, exp, focus;

  /// Shows lifting weights in pounds. They are always saved in kilograms.
  final bool lb;
  final double age, height;

  /// The trainer someone picked who prefers not to say their sex.
  final String? trainer;

  /// Whether the 3D trainer is a woman.
  bool get womanTrains => (sex == 'x' ? trainer ?? 'f' : sex) == 'f';
  final double? target;
  final int mins;
  final List<int> days;
  final List<String> limits;
  final bool health, cleared;
  final Map<String, bool> ticks, kit;
  final Map<String, String> swaps;

  /// The latest logged weight replaces this one after loading.
  double weight;

  Json toJson() => {
    'name': name, 'age': tidy(age), 'sex': sex, 'height': tidy(height), 'weight': tidy(weight),
    'target': target == null ? null : tidy(target!), 'goal': goal, 'active': active, 'days': days, 'mins': mins,
    'start': start, 'limits': limits, 'health': health, 'cleared': cleared, 'diet': diet, 'cuisine': cuisine,
    'ticks': ticks, 'kit': kit, 'swaps': swaps, if (trainer != null) 'trainer': trainer,
    'gear': gear, 'exp': exp, 'focus': focus, 'lb': lb, //
  };
}

extension on String {
  String get characters24 => runes.length <= 24 ? this : String.fromCharCodes(runes.take(24));
}

typedef SetLog = ({double w, int r});

class SessionExercise {
  SessionExercise({required this.id, this.eff, this.pain = false, required this.sets});
  final String id;
  final String? eff;
  final bool pain;
  final List<SetLog> sets;
}

class Session {
  Session({
    required this.key,
    required this.date,
    required this.at,
    required this.type,
    this.title = '',
    this.mins = 0,
    this.cardio = 0,
    this.ex = const [],
  });

  factory Session.from(String key, Json r) => Session(
    key: key,
    date: _isDate(r['date']) ? r['date'] : '2000-01-01',
    at: _num(r['at']),
    type: _pick(r['type'], sessionTypes.keys, 'full'),
    title: '${r['title'] ?? ''}',
    mins: _num(r['mins']).toInt(),
    cardio: _num(r['cardio']).toInt(),
    ex: [
      for (final e in _list(r['ex']).whereType<Map>())
        if (exercises.containsKey(e['id']))
          SessionExercise(
            id: e['id'],
            eff: ['easy', 'ok', 'hard'].contains(e['eff']) ? e['eff'] : null,
            pain: e['pain'] == true,
            sets: [
              for (final s in _list(e['sets']).whereType<Map>()) (w: _num(s['w']), r: _num(s['r']).toInt()),
            ],
          ),
    ],
  );

  final String key, date, type, title;
  final double at;
  final int mins, cardio;
  final List<SessionExercise> ex;
}

class Weight {
  Weight(this.key, this.date, this.kg);
  final String key, date;
  final double kg;
}

/// [k] is first, up, same or down.
class Load {
  Load(this.w, this.r, this.k, this.why);
  factory Load.from(Json j) => Load(_num(j['w']), _num(j['r'], 8).toInt(), '${j['k']}', '${j['why'] ?? ''}');
  final double w;
  final int r;
  final String k, why;
  Json toJson() => {'w': tidy(w), 'r': r, 'k': k, 'why': why};
}

class WorkoutItem {
  WorkoutItem({required this.id, required this.sets, required this.reps, required this.rest, required this.load});
  final String id;
  final int sets, rest;
  final List<int> reps;
  final Load load;
  Json toJson() => {'id': id, 'sets': sets, 'reps': reps, 'rest': rest, 'load': load.toJson()};
}

class Workout {
  Workout({required this.type, required this.title, required this.items, required this.cardio, required this.warm});
  final String type, title;
  final List<WorkoutItem> items;
  final int cardio, warm;
  Json toJson() => {
    'type': type, 'title': title, 'cardio': cardio, 'warm': warm, 'items': [for (final i in items) i.toJson()], //
  };
}

class LiveSet {
  LiveSet(this.w, this.r, [this.ok = false]);
  double w;
  int r;
  bool ok;
}

class LiveLog {
  LiveLog(this.id, this.sets, {this.eff, this.pain = false});
  String id;
  String? eff;
  bool pain;
  List<LiveSet> sets;
  bool get done => sets.every((s) => s.ok);
}

/// The workout in progress, saved after every tap.
class Live {
  Live({required this.pid, required this.date, required this.t0, required this.w, required this.log});

  static Live? from(dynamic v) {
    try {
      final j = Map<String, dynamic>.from(v as Map), w = Map<String, dynamic>.from(j['w']);
      final items = [
        for (final i in _list(w['items']))
          if (exercises.containsKey(i['id']))
            WorkoutItem(
              id: i['id'],
              sets: _num(i['sets'], 2).toInt(),
              reps: [for (final r in _list(i['reps'])) _num(r).toInt()],
              rest: _num(i['rest'], 60).toInt(),
              load: Load.from(Map<String, dynamic>.from(i['load'])),
            ),
      ];
      final log = [
        for (final g in _list(j['log']))
          if (exercises.containsKey(g['id']))
            LiveLog(
              g['id'],
              [for (final s in _list(g['sets'])) LiveSet(_num(s['w']), _num(s['r']).toInt(), s['ok'] == true)],
              eff: g['eff'],
              pain: g['pain'] == true,
            ),
      ];
      if (log.length != items.length) return null;
      return Live(
          pid: '${j['pid']}',
          date: '${j['date']}',
          t0: _num(j['t0']).toInt(),
          w: Workout(
            type: _pick(w['type'], sessionTypes.keys, 'full'),
            title: '${w['title']}',
            items: items,
            cardio: _num(w['cardio']).toInt(),
            warm: _num(w['warm'], 5).toInt(),
          ),
          log: log,
        )
        ..step = _num(j['step']).toInt()
        ..rest = j['rest'] == null ? null : _num(j['rest']).toInt()
        ..timers = {for (final e in _obj(j['card']).entries) e.key: _num(_obj(e.value)['end']).toInt()};
    } catch (_) {
      return null;
    }
  }

  final String pid, date;
  final int t0;
  final Workout w;
  final List<LiveLog> log;
  int step = 0;

  /// When the rest ends, in milliseconds since 1970.
  int? rest;

  /// End times of the warm-up and cardio countdowns.
  Map<String, int> timers = {};

  /// warm, then the exercises by index, then card, then cool.
  List<String> get stages => [
    if (w.type != 'cardio') 'warm',
    for (var i = 0; i < w.items.length; i++) '$i',
    if (w.cardio > 0) 'card',
    'cool',
  ];

  Json toJson() => {
    'pid': pid, 'date': date, 't0': t0, 'w': w.toJson(), 'step': step, 'rest': ?rest,
    'card': {for (final e in timers.entries) e.key: {'end': e.value}},
    'log': [
      for (final g in log)
        {
          'id': g.id, 'eff': g.eff, 'pain': g.pain,
          'sets': [for (final s in g.sets) {'w': tidy(s.w), 'r': s.r, 'ok': s.ok}], //
        },
    ],
  };
}
