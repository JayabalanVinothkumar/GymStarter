/// The muscles of the 3D body, what each one does, and how much every exercise asks of them.
///
/// The levels are the usual textbook roles: 3 does most of the work, 2 helps clearly, 1 holds the body steady.
/// They are not measurements.
library;

import 'more.dart';

class Muscle {
  const Muscle(this.name, this.de, this.parts, this.does, this.yaw, this.at);
  final String name, de;

  /// The parts of the 3D body that belong to it.
  final List<String> parts;
  final String does;

  /// Where to look from to see it best (0 side, 1.57 front, -1.57 back) and how high it is, in metres.
  final double yaw, at;
}

const muscles = <String, Muscle>{
  'chest': Muscle('Chest', 'Brust', ['chest'], 'Pushes your arms forward and together, like closing a heavy door.', 1.3, 1.35),
  'front': Muscle('Front shoulders', 'Vordere Schulter', ['delt_front'], 'Lifts your arms to the front and helps every push.', 1.0, 1.4),
  'side': Muscle('Side shoulders', 'Seitliche Schulter', ['delt_side'], 'Lifts your arms out to the side and gives the shoulders their width.', .3, 1.4),
  'rear': Muscle('Rear shoulders', 'Hintere Schulter', ['delt_rear'], 'Pulls your arms back and keeps the shoulders from rolling forward.', -1.2, 1.4),
  'biceps': Muscle('Biceps', 'Bizeps', ['biceps'], 'Bends the elbow. You use it to carry and lift bags.', .9, 1.25),
  'triceps': Muscle('Triceps', 'Trizeps', ['triceps'], 'Straightens the elbow, for example when you push yourself up from a chair.', -.8, 1.25),
  'forearms': Muscle('Forearms and grip', 'Unterarme', ['forearm'], 'Closes your hand and holds on to the weight.', .5, 1.05),
  'upperback': Muscle('Upper back', 'Oberer Rücken', ['traps', 'upperback'], 'Pulls the shoulder blades together and holds you upright at a desk.', -1.4, 1.38),
  'lats': Muscle('Lats', 'Latissimus', ['lats'], 'The widest back muscle. Pulls your arms down and towards your body.', -1.2, 1.2),
  'lowerback': Muscle('Lower back', 'Rückenstrecker', ['erector'], 'Runs along the spine and keeps it straight when you lift something.', -1.5, 1.12),
  'abs': Muscle('Abs', 'Gerader Bauchmuskel', ['abs'], 'Stops your back from arching and links your upper and lower body.', 1.4, 1.14),
  'obliques': Muscle('Side abs', 'Schräge Bauchmuskeln', ['obliques', 'serratus'], 'Turns your trunk, and stops it from turning or leaning.', .6, 1.14),
  'hipflexors': Muscle('Hip flexors', 'Hüftbeuger', ['hipflexor'], 'Lifts your knee, on stairs and with every step.', 1.4, .95),
  'glutes': Muscle('Glutes', 'Gesäß', ['glutes', 'abductor'], 'The largest muscle. Stands you up, climbs stairs and steadies the hips.', -1.2, .92),
  'quads': Muscle('Front thighs', 'Quadrizeps', ['quads'], 'Straightens the knee. Works when you stand up, climb and brake downhill.', 1.1, .72),
  'hams': Muscle('Back of the thighs', 'Beinbeuger', ['hams'], 'Bends the knee and moves the hip back. Protects the knee when you run.', -1.4, .68),
  'adductors': Muscle('Inner thighs', 'Adduktoren', ['adductor'], 'Pulls the legs together and helps you out of a deep squat.', 1.4, .74),
  'calves': Muscle('Calves', 'Waden', ['calves'], 'Pushes you off the ground and pumps blood back up while you walk.', -1.1, .35),
  'shins': Muscle('Shins', 'Schienbeinmuskeln', ['shins'], 'Lifts the front of the foot, so you do not trip.', .9, .3),
};

/// How hard each exercise works a muscle, from 3 to 1.
final work = <String, Map<String, int>>{
  for (final e in moreExercises.entries) e.key: (e.value['m'] as Map).cast<String, int>(),
  ..._work,
};
const _work = <String, Map<String, int>>{
  'legpress': {'quads': 3, 'glutes': 2, 'adductors': 2, 'hams': 1, 'calves': 1},
  'goblet': {'quads': 3, 'glutes': 3, 'adductors': 2, 'abs': 1, 'lowerback': 1, 'upperback': 1, 'biceps': 1},
  'stepup': {'quads': 3, 'glutes': 3, 'hams': 1, 'calves': 1},
  'rdl': {'hams': 3, 'glutes': 3, 'lowerback': 2, 'forearms': 1, 'lats': 1},
  'bridge': {'glutes': 3, 'hams': 2, 'lowerback': 1, 'abs': 1},
  'legcurl': {'hams': 3, 'calves': 1},
  'chestpress': {'chest': 3, 'front': 2, 'triceps': 2},
  'pushup': {'chest': 3, 'triceps': 2, 'front': 2, 'abs': 1, 'obliques': 1},
  'row': {'upperback': 3, 'lats': 3, 'rear': 2, 'biceps': 2, 'forearms': 1, 'lowerback': 1},
  'latpull': {'lats': 3, 'upperback': 2, 'biceps': 2, 'rear': 1, 'forearms': 1},
  'facepull': {'rear': 3, 'upperback': 3, 'biceps': 1, 'forearms': 1},
  'shoulderpress': {'front': 3, 'side': 2, 'triceps': 2, 'upperback': 1},
  'curl': {'biceps': 3, 'forearms': 2, 'front': 1},
  'pushdown': {'triceps': 3, 'forearms': 1, 'abs': 1},
  'calf': {'calves': 3},
  'deadbug': {'abs': 3, 'obliques': 2, 'hipflexors': 2},
  'plank': {'abs': 3, 'obliques': 2, 'glutes': 1, 'quads': 1, 'front': 1},
  'balance': {'glutes': 3, 'calves': 2, 'shins': 2, 'quads': 1, 'abs': 1},
  'walk': {'calves': 2, 'glutes': 2, 'quads': 2, 'hams': 1, 'shins': 1},
  'bike': {'quads': 3, 'glutes': 2, 'hams': 1, 'calves': 1},
  'cross': {'quads': 3, 'glutes': 2, 'hams': 1, 'calves': 1, 'upperback': 1, 'triceps': 1},
};

/// What you get from it after some weeks.
final gain = <String, String>{..._gain, for (final e in moreExercises.entries) e.key: e.value['gain'] as String};
const _gain = <String, String>{
  'legpress': 'Stronger legs for stairs, hills and getting up from low seats.',
  'goblet': 'Legs, hips and trunk learn to work together, as they do when you lift a box.',
  'stepup': 'Each leg gets strong on its own, which makes stairs easier.',
  'rdl': 'You learn to lift from the hips, which spares your lower back.',
  'bridge': 'Stronger hips. That helps if you sit a lot.',
  'legcurl': 'Balances strong front thighs and supports the knee.',
  'chestpress': 'More pushing strength, and a fuller chest over time.',
  'pushup': 'Pushing strength with a firm trunk, and you can do it anywhere.',
  'row': 'A stronger upper back, so sitting upright costs less effort.',
  'latpull': 'Pulling strength and a wider back, a first step to pull-ups.',
  'facepull': 'Trains the small muscles behind the shoulder that desk work forgets.',
  'shoulderpress': 'Makes it easier to put things on a high shelf.',
  'curl': 'Stronger arms for carrying, and better grip.',
  'pushdown': 'Firmer upper arms, and more power for every push exercise.',
  'calf': 'Stronger ankles, and a better push-off when you walk or run.',
  'deadbug': 'Teaches the trunk to stay still while arms and legs move.',
  'plank': 'A trunk that holds steady when you lift, carry or run.',
  'balance': 'Steadier hips and ankles, so you trip less easily.',
  'walk': 'More stamina for the heart with little load on the joints.',
  'bike': 'Stamina and leg endurance without impact on the knees.',
  'cross': 'Stamina with arms and legs together, without impact.',
};

const levels = {3: 'Main work', 2: 'Helps', 1: 'Steadies'};

/// The muscles of an exercise, hardest working first.
List<(String, int)> workOf(String id) => [
  for (final l in [3, 2, 1])
    for (final e in (work[id] ?? const <String, int>{}).entries)
      if (e.value == l) (e.key, l),
];

/// The exercises that train a muscle, best first.
List<(String, int)> exercisesFor(String muscle) => [
  for (final l in [3, 2])
    for (final e in work.entries)
      if (e.value[muscle] == l) (e.key, l),
];

/// Sets per muscle. A set counts fully for the main muscles and half for the helpers, the usual way to count.
Map<String, double> setsPerMuscle(Iterable<(String, int)> done) {
  final out = <String, double>{};
  for (final (id, sets) in done) {
    for (final e in (work[id] ?? const <String, int>{}).entries) {
      final share = const {3: 1.0, 2: .5}[e.value];
      if (share != null && sets > 0) out[e.key] = (out[e.key] ?? 0) + sets * share;
    }
  }
  return out;
}

/// The main muscles of a workout, most used first.
List<String> mainMuscles(Iterable<String> ids) {
  final sum = setsPerMuscle([for (final i in ids) (i, 1)]), keys = sum.keys.toList();
  return keys..sort((a, b) => sum[b]!.compareTo(sum[a]!));
}
