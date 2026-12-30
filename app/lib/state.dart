/// The app's memory while it runs: who is training, what they did, and the workout in progress.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'bridge.dart';
import 'coach.dart' as c;
import 'data.dart';
import 'models.dart';
import 'store.dart';
import 'words.dart' show onRack;

final app = AppState();

class AppState extends ChangeNotifier {
  final store = Store();
  List<Profile> profiles = [];
  Profile? _me;
  List<Session> sessions = [];
  List<Weight> weights = [];
  Live? live;

  Profile get me => _me!;
  bool get hasProfile => _me != null;

  /// Whether the 3D trainer is a woman.
  bool get woman => _me?.womanTrains ?? true;
  String get today => c.ymd(DateTime.now());
  bool get training => live != null && live!.pid == _me?.id;

  void open() {
    store.open();
    live = store.live;
    Bridge.onInstallChange(notifyListeners);
    load();
  }

  void load() {
    profiles = [for (final e in store.list('p_').entries) Profile.from(e.key.substring(2), e.value)];
    final active = store.device('active');
    _me = profiles.where((p) => p.id == active).firstOrNull ?? profiles.firstOrNull;
    sessions = [];
    weights = [];
    if (_me case final p?) {
      sessions = [for (final e in store.list('s_${p.id}_').entries) Session.from(e.key, e.value)]
        ..sort((a, b) => a.at.compareTo(b.at));
      weights = [
        for (final e in store.list('w_${p.id}_').entries)
          if (e.value['kg'] is num && RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(e.key.split('_')[2]))
            Weight(e.key, e.key.split('_')[2], (e.value['kg'] as num).toDouble()),
      ]..sort((a, b) => a.date.compareTo(b.date));
      if (weights.isNotEmpty) p.weight = weights.last.kg;
    }
    notifyListeners();
  }

  // ---------- profile ----------
  void _save(Json change) {
    store.put('p_${me.id}', {...me.toJson(), ...change});
    load();
  }

  void toggleTick(String k) => _save({'ticks': {...me.ticks, k: !(me.ticks[k] ?? false)}});
  void toggleKit(String k) => _save({'kit': {...me.kit, k: !(me.kit[k] ?? false)}});
  void swap(String a, String? b) => _save({'swaps': {...me.swaps, a: ?b}..removeWhere((k, _) => k == a && b == null)});

  void usePounds(bool lb) => _save({'lb': lb});

  /// Whether the 3D figure shows its muscles instead of the dressed body.
  bool get muscleLook => store.device('look') != 'body';
  set muscleLook(bool v) {
    store.setDevice({'look': v ? 'muscles' : 'body'});
    notifyListeners();
  }

  /// Adds a workout from before, typed in by hand.
  void addPast({required String date, required String type, required String title, required int mins, required List<(String, List<SetLog>)> ex}) {
    // Several workouts on one day keep their order.
    var at = c.dayOf(date).millisecondsSinceEpoch;
    while (sessions.any((s) => s.key == 's_${me.id}_$at')) {
      at += 60000;
    }
    store.put('s_${me.id}_$at', {
      'date': date, 'at': at, 'type': type, 'title': title, 'mins': mins, 'cardio': type == 'cardio' ? mins : 0,
      'ex': [for (final (id, sets) in ex) {'id': id, 'eff': null, 'pain': false, 'sets': [for (final s in sets) {'w': tidy(s.w), 'r': s.r}]}], //
    });
    load();
  }

  void use(String id) {
    store.setDevice({'active': id});
    load();
  }

  void saveProfile(String id, Json p, {required bool newWeight}) {
    store.put('p_$id', {'ticks': {}, 'kit': {}, 'swaps': {}, ...?store.list('p_$id')['p_$id'], ...p});
    if (newWeight) store.put('w_${id}_$today', {'kg': p['weight']});
    store.setDevice({'active': id, 'draft': null});
    load();
  }

  void deleteProfile() {
    for (final s in sessions) {
      store.delete(s.key);
    }
    for (final w in weights) {
      store.delete(w.key);
    }
    store.delete('p_${me.id}');
    if (training) setLive(null);
    store.setDevice({'active': null});
    load();
  }

  void logWeight(double kg) {
    store.put('w_${me.id}_$today', {'kg': tidy((kg * 10).round() / 10)});
    load();
  }

  void deleteDoc(String key) {
    store.delete(key);
    load();
  }

  // ---------- workout ----------
  void setLive(Live? l) {
    live = l;
    store.live = l;
    notifyListeners();
  }

  /// Changes the workout in progress and saves it.
  void edit(void Function(Live l) f) {
    f(live!);
    setLive(live);
  }

  void start(String? feel, String type) {
    final w = c.workout(me, sessions, type, feel, today);
    setLive(
      Live(
        pid: me.id,
        date: today,
        t0: DateTime.now().millisecondsSinceEpoch,
        w: w,
        log: [
          for (final i in w.items) LiveLog(i.id, [for (var n = 0; n < i.sets; n++) LiveSet(onRack(i.id, i.load.w), i.load.r)]),
        ],
      ),
    );
  }

  /// Puts another exercise in place of number [i], for today only.
  void swapLive(int i, String id) => edit((l) {
    final old = l.w.items[i], ex = exercises[id]!;
    final r = ex['reps'] != null
        ? (ex['reps'] as List).cast<int>()
        : exercises[old.id]!['reps'] != null
        ? [10, 12]
        : old.reps;
    final load = c.loadFor(me, sessions, id, r, today);
    l.w.items[i] = WorkoutItem(id: id, sets: old.sets, reps: r, rest: old.rest, load: load);
    l.log[i] = LiveLog(id, [for (var n = 0; n < old.sets; n++) LiveSet(onRack(id, load.w), load.r)]);
    l.rest = null;
  });

  /// Saves the workout. Returns null when no set was ticked.
  Finished? finish() {
    final l = live!, at = DateTime.now().millisecondsSinceEpoch;
    final ex = [
      for (final g in l.log)
        if (g.sets.any((s) => s.ok) || g.pain)
          SessionExercise(id: g.id, eff: g.eff, pain: g.pain, sets: [
            for (final s in g.sets)
              if (s.ok) (w: s.w, r: s.r),
          ]),
    ];
    if (l.w.type != 'cardio' && ex.isEmpty) return null;
    final mins = math.min(180, math.max(1, ((at - l.t0) / 6e4).round())), before = sessions;
    store.put('s_${me.id}_$at', {
      'date': l.date, 'at': at, 'type': l.w.type, 'title': l.w.title, 'mins': mins, 'cardio': l.w.cardio,
      'ex': [
        for (final e in ex)
          {'id': e.id, 'eff': e.eff, 'pain': e.pain, 'sets': [for (final s in e.sets) {'w': tidy(s.w), 'r': s.r}]}, //
      ],
    });
    live = null;
    store.live = null;
    load();
    return (
      first: sessions.length == 1,
      mins: mins,
      sets: ex.fold(0, (s, e) => s + e.sets.length),
      ups: [
        for (final e in ex)
          if (c.past(before, e.id).lastOrNull case final h? when e.sets.isNotEmpty && c.topWeight(e) > c.topWeight(h.e))
            exercises[e.id]!['n'] as String,
      ],
      pain: ex.any((e) => e.pain),
    );
  }

  /// The type of workout to offer when someone trains on any day.
  String get typeForToday {
    final done = c.lifts(sessions), ph = c.phaseFor(me, done.length);
    return c.typeOn(me, ph, today) ??
        (c.needsDoctor(me)
            ? 'cardio'
            : ph.id == 'learn' || me.days.length < 4
            ? 'full'
            : done.lastOrNull?.type == 'upper'
            ? 'lower'
            : 'upper');
  }
}

typedef Finished = ({bool first, int mins, int sets, List<String> ups, bool pain});
