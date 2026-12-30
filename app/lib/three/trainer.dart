/// The 3D trainer and the equipment for every exercise.
///
/// Each exercise is two poses drawn from the side. Knees and elbows are solved, so limbs never change length.
library;

import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart' show PhysicallyBasedMaterial;

import '../muscles.dart';
import 'figure.dart';
import 'kit.dart';

part 'moves.dart';

typedef P2 = (double, double);

/// A pose seen from the side, on a 100-to-the-metre style grid with the floor at y 149.
/// Shoulder, hip, ankle, hand, and for lying poses the head.
class _Pose {
  const _Pose(this.s, this.h, this.f, this.w, [this.head]);
  final P2 s, h, f, w;
  final P2? head;
}

class _Move {
  const _Move(
    this.a,
    this.b, {
    this.knee = -1,

    this.foot2,
    this.hand2,
    this.elbowAt,
    this.toe,
    this.handZ = (.22, .22),
    this.footZ = .11,
    this.flare = 0,
    this.view = .62,
    this.zoom = 1,
    this.look = .92,
    this.tip,
    this.footZ2,
    this.rise = 0,
  });
  final _Pose a, b;

  /// Which way the joint bends.
  final double knee;

  /// The far foot and hand, when they move on their own.
  final (P2, P2)? foot2, hand2;
  final P2? elbowAt, toe;

  /// How far the hands and feet are from the middle.
  final (double, double) handZ;
  final double footZ;

  /// How far the elbows point outwards, in degrees.
  final double flare;

  /// The feet at the end, when they move apart or together.
  final double? footZ2;

  /// The way the toes point, in degrees: near foot at the start and the end, then the far foot.
  final List<double>? tip;

  /// How far the shoulders lift, in metres.
  final double rise;

  /// Camera: start angle, distance and height of the point it looks at.
  final double view, zoom, look;
}

/// How the hands hold on, by exercise: degrees of turning (0 palms up in a curl, 90 thumbs up, 180 palms down) and how
/// closed the fist is.
const _hold = <String, (double, double)>{
  'goblet': (70, .8), 'stepup': (90, .35), 'rdl': (175, 1), 'bridge': (180, .05), 'legpress': (90, 1), 'legcurl': (90, 1),
  'chestpress': (90, 1), 'pushup': (180, 0), 'row': (165, 1), 'latpull': (170, 1), 'facepull': (130, 1), 'shoulderpress': (175, 1),
  'curl': (0, 1), 'pushdown': (175, 1), 'calf': (175, .9), 'deadbug': (90, .2), 'plank': (90, 1), 'balance': (170, .5),
  'walk': (90, .4), 'bike': (170, 1), 'cross': (90, 1), 'stand': (45, .15), //
};

/// Where the hands stay on something fixed. Elsewhere they move with the shoulders.
const _fixedHands = {..._fixedMore, 'pushup', 'bike', 'calf', 'balance', 'legpress', 'legcurl', 'plank', 'bridge'};

const _moves = <String, _Move>{
  'stand': _Move(
    _Pose((117, 44), (116, 88), (116, 146), (122, 92)),
    _Pose((117, 44), (116, 88), (116, 146), (122, 91)),
    handZ: (.33, .33), footZ: .13, view: 1.35, look: .92, //
  ),
  'legpress': _Move(
    _Pose((48, 70), (76, 108), (122, 84), (70, 104)),
    _Pose((48, 70), (76, 108), (130, 79), (70, 104)),
    handZ: (.27, .27), view: .75, zoom: 1.12, look: .7, //
  ),
  'goblet': _Move(
    _Pose((120, 44), (118, 88), (118, 146), (136, 58)),
    _Pose((128, 72), (98, 112), (118, 146), (146, 86)),
    handZ: (.045, .045), footZ: .19, flare: 35, look: .86, //
  ),
  'stepup': _Move(
    _Pose((104, 56), (102, 98), (136, 126), (98, 98)),
    _Pose((137, 26), (136, 68), (136, 126), (134, 68)),
    foot2: ((102, 146), (122, 118)), handZ: (.24, .24), zoom: 1.18, look: 1.05, //
  ),
  'rdl': _Move(
    _Pose((116, 42), (114, 86), (114, 146), (122, 88)),
    _Pose((142, 76), (100, 88), (114, 146), (138, 120)),
    handZ: (.2, .2), view: .5, look: .86, //
  ),
  'bridge': _Move(
    _Pose((66, 132), (110, 134), (146, 140), (104, 138), (48, 132)),
    _Pose((66, 132), (106, 112), (146, 140), (104, 138), (48, 132)),
    handZ: (.27, .27), footZ: .13, zoom: .92, look: .35, //
  ),
  'legcurl': _Move(
    _Pose((82, 52), (86, 98), (149, 104), (104, 92)),
    _Pose((82, 52), (86, 98), (116, 130), (104, 92)),
    handZ: (.24, .24), view: .8, look: .75, //
  ),
  'chestpress': _Move(
    _Pose((90, 62), (90, 108), (118, 146), (108, 66)),
    _Pose((90, 62), (90, 108), (118, 146), (133, 66)),
    handZ: (.27, .22), footZ: .17, flare: 55, view: .85, zoom: 1.08, look: .95, //
  ),
  'pushup': _Move(
    _Pose((128, 58), (96, 92), (48, 132), (150, 96)),
    _Pose((140, 80), (98, 100), (48, 132), (150, 96)),
    knee: 1, handZ: (.25, .25), flare: 40, look: .55, //
  ),
  'row': _Move(
    _Pose((92, 66), (82, 110), (142, 118), (134, 80)),
    _Pose((80, 65), (82, 110), (142, 118), (104, 90)),
    handZ: (.06, .1), flare: 12, view: .7, zoom: 1.1, look: .7, //
  ),
  'latpull': _Move(
    _Pose((98, 66), (98, 110), (126, 146), (110, 27)),
    _Pose((94, 67), (98, 110), (126, 146), (112, 64)),
    handZ: (.36, .36), footZ: .15, flare: 65, view: 1, zoom: 1.2, look: 1, //
  ),
  'facepull': _Move(
    _Pose((98, 50), (96, 94), (92, 146), (141, 44)),
    _Pose((96, 50), (96, 94), (92, 146), (114, 38)),
    handZ: (.07, .25), flare: 80, view: .8, zoom: 1.12, look: .9, //
  ),
  'shoulderpress': _Move(
    _Pose((92, 64), (92, 108), (120, 146), (104, 54)),
    _Pose((92, 64), (92, 108), (120, 146), (98, 22)),
    handZ: (.28, .24), footZ: .17, flare: 60, view: .85, zoom: 1.14, look: .92, //
  ),
  'curl': _Move(
    _Pose((116, 42), (114, 86), (114, 146), (122, 85)),
    _Pose((116, 42), (114, 86), (114, 146), (134, 48)),
    handZ: (.25, .27), view: .8, //
  ),
  'pushdown': _Move(
    _Pose((110, 44), (104, 88), (104, 146), (131, 58)),
    _Pose((110, 44), (104, 88), (104, 146), (122, 86)),
    handZ: (.12, .12), view: .45, zoom: 1.2, look: .98, //
  ),
  'calf': _Move(
    _Pose((112, 42), (112, 86), (112, 146), (138, 72)),
    _Pose((112, 26), (112, 70), (112, 129), (138, 66)),
    toe: (126, 134), view: .4, zoom: 1.1, look: 1, //
  ),
  'deadbug': _Move(
    _Pose((82, 132), (126, 134), (166, 104), (82, 90), (64, 132)),
    _Pose((82, 132), (126, 134), (186, 126), (42, 112), (64, 132)),
    foot2: ((166, 104), (166, 104)), hand2: ((82, 90), (82, 90)), handZ: (.17, .17),
    zoom: 1, look: .4, //
  ),
  'plank': _Move(
    _Pose((142, 112), (98, 122), (38, 136), (164, 138), (160, 104)),
    _Pose((142, 111), (98, 119), (38, 136), (164, 138), (160, 103)),
    knee: 1, elbowAt: (142, 138), handZ: (.15, .15), footZ: .08, look: .3, //
  ),
  'balance': _Move(
    _Pose((116, 42), (116, 86), (116, 146), (118, 86)),
    _Pose((116, 42), (116, 86), (116, 146), (146, 66)),
    foot2: ((116, 146), (128, 116)), handZ: (.24, .26), footZ: .07, //
  ),
  'walk': _Move(
    _Pose((110, 40), (106, 84), (128, 142), (126, 76)),
    _Pose((110, 40), (106, 84), (86, 138), (94, 78)),
    foot2: ((86, 138), (128, 142)), hand2: ((94, 78), (126, 76)), footZ: .08, //
  ),
  'bike': _Move(
    _Pose((112, 48), (92, 88), (118, 138), (148, 74)),
    _Pose((112, 48), (92, 88), (118, 112), (148, 74)),
    foot2: ((118, 112), (118, 138)), footZ: .12, look: .85, //
  ),
  'cross': _Move(
    _Pose((112, 38), (110, 82), (134, 134), (142, 62)),
    _Pose((112, 38), (110, 82), (88, 134), (126, 76)),
    foot2: ((88, 134), (134, 134)), hand2: ((126, 76), (142, 62)), //
  ),
};

/// Moves that go down first: the working muscles are longest at the end and contract on the way back.
bool startsDown(String id) => const {'goblet', 'rdl', 'pushup', ..._downMore}.contains(id);

/// Moves where the working muscles keep their length and hold the body still.
bool holdsStill(String id) => const {'plank', 'deadbug', 'balance', 'wallsit', 'birddog'}.contains(id);

_Move? _moveOf(String id) => _moves[id] ?? _more[id];
/// Whether the weight can be picked in 3D, from a stack or a rack. A barbell is loaded with the buttons.
bool canLift(String id) => !const {'bbsquat', 'bbbench', 'deadlift', 'ohp', 'bbrow', 'hipthrust', 'bbcurl', 'cablefly'}.contains(id);

bool hasMove(String id) => _moveOf(id) != null;

const _u = 1 / 70;
double _x(double x) => (x - 118) * _u;
double _y(double y) => (149 - y) * _u;
Vector3 _at(P2 p, [double z = 0]) => Vector3(_x(p.$1), _y(p.$2), z);
P2 _mix(P2 a, P2 b, double t) => (lerp(a.$1, b.$1, t), lerp(a.$2, b.$2, t));

/// Where the trainer and the weight are at one moment, for the equipment to follow.
class _Now {
  late double t;
  late Vector3 handL, handR, footL, footR, toeL;
  Vector3 get hands => (handL + handR) * .5;
  Vector3 get feet => (footL + footR) * .5;
}

typedef _Update = void Function(_Now n);

class Trainer {
  /// [far] draws a lighter body, for people in the distance. [ghost] draws only the body, in one colour.
  Trainer(this.m, this.id, {Who who = Who.man, bool far = false, Color? ghost}) : _mv = _moveOf(id)!, _body = Body(who, far: far, ghost: ghost), _ghost = ghost != null {
    root
      ..add(_body.root)
      ..add(_gear);
    if (ghost == null) _buildGear();
    pose(0);
  }

  final Mats m;
  final String id;
  final _Move _mv;
  final Body _body;
  Anatomy? _bare;

  /// The figure on show: the sculpted body, or the bones while one muscle is looked at.
  Figure get body => (focus != null || muscleLook) && _bare != null ? _bare! : _body;

  /// Shows all the muscles instead of the dressed body, as soon as they are loaded.
  bool get muscleLook => _muscleLook;
  bool _muscleLook = false;
  set muscleLook(bool v) {
    if (v == _muscleLook) return;
    _muscleLook = v;
    if (v && _bare == null) unawaited(Anatomy.load().catchError((Object _) {}));
  }

  /// Muscles by level. Set it to colour the body by something else than the exercise.
  late Map<String, double> tones = {for (final e in (work[id] ?? const <String, int>{}).entries) e.key: e.value.toDouble()};

  /// Shows one muscle alone on the bones, as soon as they are loaded.
  String? get focus => _focus;
  String? _focus;
  set focus(String? k) {
    if (k == _focus) return;
    _focus = k;
    if (k != null && _bare == null) unawaited(Anatomy.load().catchError((Object _) {}));
  }

  final bool _ghost;
  final Node root = Node();
  final Node _gear = Node();
  final _updates = <_Update>[];
  final _now = _Now();

  double get view => _mv.view;
  double get zoom => _mv.zoom;
  double get look => _mv.look;

  /// Machines are wide, so the camera aims between the trainer and the stack.
  double get pan => stack == null ? 0 : stack!.root.position.x < 0 ? -.42 : .42;

  // ---------- body ----------
  final _shoes = [Node(), Node()]; // for the bones only, the sculpted body has its own

  void _buildBare() {
    _bare = Anatomy();
    root.add(_bare!.root);
    for (final shoe in _shoes) {
      // Sole down (-y), toe forward (+x).
      shoe
        ..add(part(skin([(-.052, .115, .042, .045), (-.044, .12, .046, .045), (-.01, .105, .045, .036), (.022, .066, .042, .002), (.056, .05, .042, -.006)]), m.cover))
        ..add(part(skin([(-.062, .117, .043, .045), (-.05, .122, .047, .045)]), m.chalk))
        ..add(part(lathe([(0, -.0621), (.1, -.0621)], segments: 24), m.chalk, Vector3(.045, 0, 0))..scale = Vector3(1.15, 1, .42));
      root.add(shoe);
    }
  }

  /// Puts everything where it is at [t], from 0 (start) to 1 (end of the effort).
  void pose(double t) {
    if ((focus != null || muscleLook) && _bare == null && Anatomy.ready) _buildBare();
    _bare?.whole = focus == null;
    final body = this.body, z0 = body.size, bare = identical(body, _bare);
    _body.root.visible = !bare;
    _bare?.root.visible = bare;
    for (final s in _shoes) {
      s.visible = bare;
    }
    final a = _mv.a, b = _mv.b;
    final s = _mix(a.s, b.s, t), h = _mix(a.h, b.h, t), f = _mix(a.f, b.f, t), w = _mix(a.w, b.w, t);
    final hip = _at(h), drawn = _at(s);
    if (id == 'plank') {
      // Shorter arms bring the body closer to the mat.
      final d = .2876 - z0.upperArm + (bare ? 0 : .028);
      hip.y -= d * .7;
      drawn.y -= d;
    }
    // The sculpted bodies have shorter arms, so they stand a little closer to the bench.
    final closer = Vector3(id == 'pushup' && !bare ? .16 : 0, 0, 0);
    hip.add(closer);
    drawn.add(closer);
    final upN = (drawn - hip).normalized();
    final front = Vector3(upN.y, -upN.x, 0);
    final chest = hip + upN * z0.trunk;
    body
      ..bone('pelvis', hip, upN, front)
      ..bone('chest', chest, upN, front);

    // The poses are drawn with a longer trunk. Free hands move along with the shoulders.
    final shift = chest - (drawn - upN * .035);
    if (_fixedHands.contains(id)) shift.setFrom(_mv.elbowAt == null && id != 'bridge' ? Vector3.zero() : Vector3(shift.x, 0, 0));

    final lying = a.head != null, headUp = id == 'plank' ? (upN - front * .1).normalized() : id == 'crunch' ? (upN + Vector3(.25 * t, .1 * t, 0)).normalized() : lying ? Vector3(-1, .06, 0).normalized() : (upN * .75 + Vector3(0, .25, 0)).normalized();
    final headFront = id == 'plank' ? front : lying ? (id == 'crunch' ? front + Vector3(.3 * t, 0, 0) : Vector3(.06, 1, 0)) : front + Vector3(.35, 0, 0), neckUp = (upN + headUp).normalized();
    final neck = chest + upN * z0.neckUp + front * z0.neckFront, neckFront = Vector3(neckUp.y, -neckUp.x, 0);
    body
      ..bone('neck', neck, neckUp, neckFront)
      ..bone('head', neck + neckUp * z0.headUp + neckFront * z0.headFront, headUp, headFront);

    final f2 = _mv.foot2 == null ? f : _mix(_mv.foot2!.$1, _mv.foot2!.$2, t);
    final w2 = _mv.hand2 == null ? w : _mix(_mv.hand2!.$1, _mv.hand2!.$2, t);
    final hz = lerp(_mv.handZ.$1, _mv.handZ.$2, t), n = _now..t = t;
    final (roll, fist) = _hold[id] ?? _holdMore[id] ?? (90.0, 1.0);
    // The model's left side is at negative z.
    for (final (i, z) in const [1.0, -1.0].indexed) {
      final ft = i == 0 ? f : f2, hd = i == 0 ? w : w2, side = i == 0 ? '_r' : '_l';
      // legs
      final hipJ = hip + Vector3(0, 0, z * z0.hip), footZ = lerp(_mv.footZ, _mv.footZ2 ?? _mv.footZ, t);
      // The poses are drawn for an ankle .062 above the sole.
      final drawnFoot = _at(ft, z * footZ) + closer + (bare ? Vector3.zero() : Vector3(0, const {'bridge': .035, 'plank': .03}[id] ?? 0, 0)), foot = drawnFoot - _soleAt(drawnFoot, i == 1 && _mv.foot2 != null, t) * (z0.sole - .0621);
      final bend = _bend(h, ft, _mv.knee) + Vector3(0, 0, z * (footZ - .1) * 2.2);
      final (knee, ankle) = _reach(hipJ, foot, z0.thigh, z0.shin, bend);
      // Straight legs may sag either way, but the kneecap always looks where the belly looks.
      final kneecap = const {'plank', 'pushup', 'floorpushup', 'pike', 'superman', 'pronepull'}.contains(id) ? front : bend;
      body
        ..bone('thigh$side', knee, hipJ - knee, kneecap)
        ..bone('shin$side', ankle, knee - ankle, kneecap);
      Vector3 sole, toeDir;
      if (_mv.toe != null) {
        toeDir = _at(_mv.toe!, ankle.z) - ankle;
        sole = Vector3(toeDir.y, -toeDir.x, 0);
      } else {
        (toeDir, sole) = _foot(ankle, i == 1 && _mv.foot2 != null, t);
      }
      final toes = toeDir + Vector3(0, 0, z * (footZ > .14 ? .3 : .08));
      body.bone('foot$side', ankle, -sole, toes);
      _shoes[i]
        ..position = ankle
        ..rotation = axes(-sole, toes);
      // arms, with the shoulder rising as the arm goes up
      var shoJ = chest + Vector3(0, 0, z * z0.shoulder);
      final hand = _at(hd, z * hz) + shift + Vector3(0, id == 'plank' && !bare ? .022 : 0, 0) + upN * (_mv.rise * t);
      final lift = smooth(((hand - shoJ).normalized().dot(upN) + .1) / 1.1);
      shoJ += upN * (_mv.rise * t);
      shoJ += upN * (.045 * lift) - Vector3(0, 0, z * .018 * lift);
      // Hanging arms pull the shoulders of the sculpted body down and in.
      if (!bare) shoJ -= (upN * .014 + Vector3(0, 0, z * .022)) * (1 - lift);
      Vector3 elbow, wrist, pole;
      if (_mv.elbowAt case final e?) {
        elbow = _at(e, z * .19) + shift;
        elbow = shoJ + (elbow - shoJ).normalized() * z0.upperArm;
        wrist = elbow + (hand - elbow).normalized() * z0.foreArm;
        pole = -front;
      } else {
        final fl = _mv.flare * math.pi / 180, inPlane = _bend(s, hd, 1);
        pole = inPlane * math.cos(fl) + Vector3(0, -.25 * math.sin(fl), z * math.sin(fl));
        (elbow, wrist) = _reach(shoJ, hand, z0.upperArm, z0.foreArm, pole);
      }
      final fore = (elbow - wrist).normalized(), inner = -pole;
      final palm0 = (inner - fore * inner.dot(fore)).normalized(), across = palm0.cross(fore) * -z;
      Vector3 turned(double part) => palm0 * math.cos(roll * part * math.pi / 180) + across * math.sin(roll * part * math.pi / 180);
      body
        ..bone('clav$side', shoJ, upN, front)
        ..bone('uarm$side', elbow, shoJ - elbow, inner)
        ..bone('farm$side', wrist, fore, turned(.12))
        ..bone('twist$side', wrist, fore, turned(.62));
      final Vector3 grip;
      if (_flatHands.contains(id) && (id != 'birddog' || i == 0 || t < .15)) {
        body.hand(side, wrist, Vector3(-1, .12, 0), Vector3(0, -1, 0), 0);
        grip = wrist;
      } else {
        body.hand(side, wrist, fore, turned(1), fist);
        grip = wrist - fore * (z0.palm * .945) + turned(1) * .03;
      }
      if (i == 0) {
        n
          ..footL = ankle
          ..toeL = ankle + toeDir.normalized() * .1
          ..handL = grip;
      } else {
        n
          ..footR = ankle
          ..handR = grip;
      }
    }
    for (final u in _updates) {
      u(n);
    }
    // Back rests and weight stacks would hide the muscle.
    _gear.visible = focus == null || stack == null;
    if (_ghost) return;
    final tension = id == 'stand' ? .5 : contraction(t);
    body.tone(focus == null ? tones : {focus!: 3}, tension);
  }

  bool get goesDownFirst => startsDown(id);
  bool get holds => holdsStill(id);

  /// How far the working muscles have contracted at [t].
  double contraction(double t) => holds ? .75 : goesDownFirst ? 1 - t : t;

  /// The way the hands, the chest, the hips or the feet travel, whichever moves most, in the side view.
  List<Vector3> path([int steps = 40]) {
    final ways = [<Vector3>[], <Vector3>[], <Vector3>[], <Vector3>[]];
    for (var i = 0; i <= steps; i++) {
      pose(i / steps);
      ways[0].add(_now.handL.clone());
      ways[1].add(body.at('chest') + Vector3(0, 0, .22));
      ways[2].add(body.at('pelvis') + Vector3(0, 0, .22));
      ways[3].add(_now.footL.clone());
    }
    pose(0);
    double far(List<Vector3> w) => (w.last - w.first).length;
    return ways.reduce((a, b) => far(b) > far(a) * 1.15 ? b : a);
  }

  /// Reaches from [a] towards [b] with two bones, bending to [pole]. Returns the middle and the end it reached.
  (Vector3, Vector3) _reach(Vector3 a, Vector3 b, double l1, double l2, Vector3 pole) {
    var d = b - a;
    final max = (l1 + l2) * .996, min = (l1 - l2).abs() + .06;
    if (d.length > max) d = d.normalized() * max;
    if (d.length < min) d = d.normalized() * min;
    final n = d.normalized(), len = d.length, p = (pole - n * pole.dot(n)).normalized();
    final along = (l1 * l1 - l2 * l2 + len * len) / (2 * len);
    return (a + n * along + p * math.sqrt(math.max(0, l1 * l1 - along * along)), a + d);
  }

  /// The side a joint between [a] and [b] bends to, in the side view.
  Vector3 _bend(P2 a, P2 b, double side) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2, d = math.max(1e-3, math.sqrt(dx * dx + dy * dy));
    return Vector3(-dy / d * side, -dx / d * side, 0);
  }

  Vector3 _soleAt(Vector3 ankle, bool far, double t) {
    if (_mv.toe == null) return _foot(ankle, far, t).$2;
    final d = (_at(_mv.toe!, ankle.z) - ankle).normalized();
    return Vector3(d.y, -d.x, 0);
  }

  (Vector3, Vector3) _foot(Vector3 ankle, bool far, double t) {
    Vector3 deg(double a) => Vector3(math.cos(a * math.pi / 180), math.sin(a * math.pi / 180), 0);
    if (_mv.tip case final d?) {
      final a = lerp(d[far ? 2 : 0], d[far ? 3 : 1], t);
      return (deg(a), deg(a - 90));
    }
    // Toe direction by exercise: most stand flat, some push against a plate.
    final a = switch (id) {
      'legpress' => 78.0,
      'row' => 72.0,
      'legcurl' => 25 - 45 * t,
      'deadbug' => 78.0,
      'plank' || 'pushup' => -62.0,
      'walk' => far ? lerp(-28, 6, t) : lerp(6, -28, t),
      _ => 0.0,
    };
    return (deg(a), deg(a - 90));
  }

  // ---------- equipment ----------
  Node _add(Node n) {
    _gear.add(n);
    return n;
  }

  /// A block given by its left, top, width and height in the side view, centred at [z] and [d] deep.
  Node _box(double x, double y, double w, double h, double d, PhysicallyBasedMaterial mat, [double z = 0, double r = .025]) =>
      _add(part(roundBox(w * _u, h * _u, d, r), mat, _at((x + w / 2, y + h / 2), z)));

  /// A tube through points of the side view.
  void _tube(List<P2> p, [double z = 0, double r = .026, PhysicallyBasedMaterial? mat]) {
    for (var i = 0; i + 1 < p.length; i++) {
      between(_add(rod(mat ?? m.frame, r)), _at(p[i], z), _at(p[i + 1], z));
      if (i > 0) _add(part(_ball, mat ?? m.frame, _at(p[i], z))..scale = Vector3.all(r));
    }
  }

  static final _ball = lathe([for (var i = 0; i <= 12; i++) (math.sin(i / 12 * math.pi), -math.cos(i / 12 * math.pi))], segments: 18);

  void _link(PhysicallyBasedMaterial mat, double r, (Vector3, Vector3) Function(_Now n) ends) {
    final n = _add(rod(mat, r));
    _updates.add((now) {
      final (a, b) = ends(now);
      between(n, a, b);
    });
  }

  /// Bars between the two hands and a grip on each.
  void _bar(double over) => _link(m.darkSteel, .017, (n) => (n.handL + Vector3(0, 0, over), n.handR - Vector3(0, 0, over)));
  void _grips(Vector3 dir) {
    for (final right in [false, true]) {
      _link(m.darkSteel, .02, (n) {
        final h = right ? n.handR : n.handL;
        return (h - dir * .075, h + dir * .075);
      });
    }
  }

  /// The weight stack of a machine.
  WeightStack? stack;
  Node? _load;
  void _stack(double x) {
    final s = stack = WeightStack(m, travel: 16 * _u)..root.position = Vector3(_x(x + 13), 0, 0);
    _add(s.root);
    _updates.add((n) => s.lift(n.t));
  }

  void _mat2() => _box(20, 141, 200, 7, .72, m.pad, 0, .02);
  void _seat(double x, double y, double w, [double depth = .4]) => _box(x, y, w, 7, depth, m.pad);

  /// The size of the dumbbells follows the weight.
  set dumbbellKg(double kg) {
    if (_load == null) return;
    _load!.removeAll();
    _load!.add(dumbbell(m, kg));
    _load2
      ?..removeAll()
      ..add(dumbbell(m, kg));
  }

  Node? _load2;
  bool get hasDumbbells => _load != null;

  void _buildGear() {
    switch (id) {
      case 'legpress':
        _tube([(36, 48), (76, 122)], .16);
        _tube([(36, 48), (76, 122)], -.16);
        for (final z in [-.16, .16]) {
          _tube([(76, 122), (112, 122)], z);
          _tube([(86, 122), (86, 147)], z);
          _tube([(48, 72), (48, 147)], z);
          _tube([(62, 104), (78, 104)], z * 1.7, .018, m.darkSteel);
        }
        final back = _add(part(roundBox(.075, .95, .38, .03), m.pad, _at((53, 92))))..rotation = axes(Vector3(-.47, .88, 0), Vector3(1, 0, 0));
        back.position += Vector3(-.02, 0, 0);
        _seat(68, 115, 26);
        for (final z in [-.2, .2]) {
          _tube([(104, 144), (190, 144)], z, .022, m.darkSteel);
        }
        final sled = _add(Node()..add(part(roundBox(.06, .8, .56, .02), m.cover, Vector3(.09, 0, 0)))
          ..add(part(roundBox(.05, .7, .09, .02), m.frame, Vector3(.14, -.34, 0))));
        _updates.add((n) => sled
          ..position = n.feet + Vector3(.0, .02, 0)
          ..rotation = axes(Vector3(-.2, .98, 0), Vector3(1, 0, 0)));
        _stack(190);
      case 'goblet':
        _load = _add(Node());
        _updates.add((n) => _load!
          ..position = n.hands + Vector3(-.005, -.01, 0)
          ..rotation = axes(Vector3(1, 0, 0), Vector3(0, 0, 1)));
      case 'stepup':
        _box(116, 131, 60, 18, .62, m.pad, 0, .03);
        _box(117, 129.6, 58, 2, .58, m.cover, 0, .01);
      case 'rdl' || 'curl':
        _load = _add(Node());
        _load2 = _add(Node());
        _updates.add((n) {
          _load!.position = n.handL;
          _load2!.position = n.handR;
        });
      case 'bridge' || 'deadbug' || 'plank':
        _mat2();
      case 'legcurl':
        for (final z in [-.17, .17]) {
          _tube([(68, 40), (74, 112), (112, 112)], z);
          _tube([(82, 112), (82, 147)], z);
          _tube([(62, 147), (132, 147)], z);
        }
        _box(66, 36, 7, 62, .38, m.pad).rotation = axes(Vector3(-.08, 1, 0), Vector3(1, 0, 0));
        _seat(72, 106, 44);
        final roll = _add(part(lathe([(0, -.2), (.055, -.2), (.06, -.19), (.06, .19), (.055, .2), (0, .2)]), m.cover))..rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0));
        for (final z in [-.23, .23]) {
          _link(m.frame, .02, (n) => (_at((115, 104), z), Vector3(roll.position.x, roll.position.y, z)));
        }
        _updates.add((n) => roll.position = n.feet + _below(n) * .11);
        _stack(186);
      case 'chestpress' || 'shoulderpress':
        _box(76, 30, 7, 80, .4, m.pad);
        _seat(76, 116, 38);
        for (final z in [-.15, .15]) {
          _tube([(76, 36), (76, 124), (112, 124)], z);
          _tube([(88, 124), (88, 147)], z);
          _tube([(64, 147), (114, 147)], z);
        }
        final press = id == 'shoulderpress', pivot = press ? const (66.0, 30.0) : const (84.0, 14.0);
        _tube([(72, 40), pivot], .15);
        _tube([(72, 40), pivot], -.15);
        for (final right in [false, true]) {
          final z = right ? -.34 : .34;
          _link(m.frame, .024, (n) => (_at(pivot, z), Vector3((right ? n.handR : n.handL).x, (right ? n.handR : n.handL).y, z)));
          _link(m.frame, .02, (n) {
            final h = right ? n.handR : n.handL;
            return (Vector3(h.x, h.y, z), h);
          });
        }
        between(_add(rod(m.frame, .024)), _at(pivot, -.36), _at(pivot, .36));
        _grips(press ? Vector3(0, 0, 1) : Vector3(0, 1, 0));
        _stack(190);
      case 'pushup':
        _box(136, 99, 60, 8, .5, m.pad);
        for (final z in [-.17, .17]) {
          _tube([(144, 107), (144, 147)], z);
          _tube([(188, 107), (188, 147)], z);
        }
      case 'row':
        _seat(56, 117, 50);
        _tube([(66, 124), (66, 147)]);
        _tube([(98, 124), (98, 147)]);
        _tube([(60, 147), (200, 147)]);
        _box(147, 100, 5, 40, .52, m.cover).rotation = axes(Vector3(.22, 1, 0), Vector3(1, 0, 0));
        _tube([(180, 147), (180, 88)], 0, .03);
        _pulley(180, 92);
        _link(m.darkSteel, .006, (n) => (n.hands, _at((180, 92))));
        _bar(.03);
        _stack(194);
      case 'latpull':
        _seat(76, 116, 40);
        _tube([(96, 122), (96, 147)], 0, .03);
        _tube([(70, 147), (200, 147)], 0, .03);
        _tube([(150, 147), (150, 2), (112, 2)], 0, .03);
        _pulley(112, 6);
        between(_add(rod(m.pad, .055)), _at((124, 96), -.24), _at((124, 96), .24));
        _tube([(124, 96), (150, 96)], 0, .02);
        _link(m.darkSteel, .006, (n) => (_at((112, 6)), n.hands));
        _bar(.16);
        _stack(188);
      case 'facepull' || 'pushdown':
        final x = id == 'facepull' ? 184.0 : 170.0, end = id == 'facepull' ? (178.0, 40.0) : (136.0, 8.0);
        for (final z in [-.16, .16]) {
          _tube([(x, 147), (x, 0)], z, .024);
        }
        between(_add(rod(m.frame, .024)), _at((x, 1), -.18), _at((x, 1), .18));
        _box(x - 26, 144, 42, 5, .5, m.frame);
        if (id == 'pushdown') _tube([(x, 4), (136, 4)], 0, .026);
        _pulley(end.$1, end.$2);
        _link(m.darkSteel, .006, (n) => (_at(end), n.hands + (_at(end) - n.hands).normalized() * (id == 'facepull' ? .13 : 0)));
        if (id == 'facepull') {
          for (final right in [false, true]) {
            _link(m.rubber, .014, (n) => (n.hands + (_at(end) - n.hands).normalized() * .13, right ? n.handR : n.handL));
          }
        } else {
          _bar(.08);
        }
        _stack(192);
      case 'calf':
        _box(118, 137, 50, 11, .62, m.pad);
        _box(119, 135.8, 48, 2, .58, m.cover, 0, .01);
        for (final z in [-.27, .27]) {
          _tube([(142, 137), (142, 66)], z, .02);
        }
        between(_add(rod(m.darkSteel, .02)), _at((142, 66), -.34), _at((142, 66), .34));
      case 'balance':
        for (final z in [-.5, .5]) {
          _tube([(170, 147), (170, 74)], z, .022);
        }
        between(_add(rod(m.darkSteel, .024)), _at((170, 74), -.62), _at((170, 74), .62));
      case 'walk':
        final deck = _add(Node()..position = _at((120, 150)));
        deck.rotation = Quaternion.axisAngle(Vector3(0, 0, 1), .045);
        deck
          ..add(part(roundBox(2.05, .1, .74, .03), m.frame, Vector3(0, -.035, 0)))
          ..add(part(roundBox(1.96, .02, .52, .01), m.rubber, Vector3(0, .022, 0)));
        for (final z in [-.33, .33]) {
          _tube([(180, 143), (166, 62), (146, 66)], z);
        }
        between(_add(rod(m.frame, .024)), _at((166, 62), -.33), _at((166, 62), .33));
        _box(160, 50, 9, 16, .4, m.rubber).rotation = axes(Vector3(-.4, 1, 0), Vector3(1, 0, 0));
        final marks = [for (var i = 0; i < 4; i++) part(roundBox(.05, .006, .5, .002), m.cover)];
        marks.forEach(deck.add);
        _belt = (s) {
          for (final (i, k) in marks.indexed) {
            k.position = Vector3(.94 - ((s * .55 + i / 4) % 1) * 1.88, .032, 0);
          }
        };
        _belt!(0);
      case 'bike':
        _box(82, 92, 22, 5, .2, m.pad);
        _tube([(92, 96), (104, 130)]);
        _tube([(104, 130), (142, 126), (148, 78)]);
        _tube([(78, 147), (166, 147)], 0, .03);
        _tube([(104, 130), (100, 147)]);
        _tube([(142, 126), (150, 147)]);
        between(_add(rod(m.darkSteel, .02)), _at((148, 76), -.26), _at((148, 76), .26));
        final wheel = _add(plate(m, .27, .07)..position = _at((142, 126)));
        wheel.rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0));
        _spin = wheel;
        for (final right in [false, true]) {
          _link(m.steel, .014, (n) => (_at((118, 125), right ? -.06 : .06), (right ? n.footR : n.footL) + Vector3(.05, -.07, right ? .05 : -.05)));
        }
      case 'cross':
        _tube([(72, 147), (180, 147)], 0, .03);
        _tube([(168, 147), (164, 60)], 0, .03);
        _box(158, 46, 9, 16, .32, m.rubber);
        final wheel = _add(plate(m, .3, .08)..position = _at((166, 124)));
        wheel.rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0));
        _spin = wheel;
        for (final right in [false, true]) {
          final pad = _add(part(roundBox(.34, .04, .13, .015), m.cover));
          _updates.add((n) => pad.position = (right ? n.footR : n.footL) + Vector3(.045, -.085, 0));
          _link(m.frame, .02, (n) => ((right ? n.footR : n.footL) + Vector3(-.05, -.12, 0), _at((166, 124), right ? -.1 : .1)));
          _link(m.frame, .02, (n) => ((right ? n.handR : n.handL) + Vector3(0, .1, 0), _at((160, 118), right ? -.22 : .22)));
        }
    }
    _more_();
    dumbbellKg = 8;
  }

  /// The direction from the ankles to the roller, under the lower legs.
  Vector3 _below(_Now n) => Vector3(math.sin(-n.t * 1.1), -math.cos(n.t * 1.1), 0);

  void _pulley(double x, double y) => _add(
    part(lathe([(0, -.02), (.05, -.02), (.04, 0), (.05, .02), (0, .02)]), m.darkSteel, _at((x, y))),
  ).rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0));

  void Function(double seconds)? _belt;
  Node? _spin;

  /// Belts and wheels that keep turning.
  void run(double seconds) {
    _belt?.call(seconds);
    _spin?.rotation = axes(Vector3(0, 0, 1), Vector3(math.cos(-seconds * 2), math.sin(-seconds * 2), 0));
  }

  /// Walking and cycling go around instead of up and down.
  bool get cyclic => _rounds.contains(id);
}

/// A stack of plates with a pin. The pin and the lifted part follow the chosen weight.
class WeightStack {
  WeightStack(this.m, {required this.travel}) {
    final frame = m.frame;
    for (final z in [-.23, .23]) {
      root.add(part(roundBox(.05, height + .32, .05, .015), frame, Vector3(0, (height + .32) / 2, z)));
    }
    root
      ..add(part(roundBox(.24, .05, .52, .02), frame, Vector3(0, height + .33, 0)))
      ..add(part(roundBox(.3, .05, .56, .02), frame, Vector3(0, .025, 0)));
    for (final z in [-.1, .1]) {
      root.add(rod(m.steel, .011)..position = Vector3(0, height / 2 + .16, z)..scale = Vector3(.011, height + .3, .011));
    }
    final g = roundBox(.2, _h - .008, .36, .01);
    for (var i = 0; i < count; i++) {
      final p = part(g, m.rubber);
      _plates.add(p);
      root.add(p);
    }
    final tick = roundBox(.004, .012, .1, .001);
    for (final p in _plates) {
      p.add(part(tick, m.frame, Vector3(-.101, 0, .1)));
      p.add(part(tick, m.frame, Vector3(.101, 0, .1)));
    }
    pin
      ..add(rod(m.steel, .012)..rotation = axes(Vector3(1, 0, 0), Vector3(0, 1, 0))..scale = Vector3(.012, .32, .012))
      ..add(part(Trainer._ball, m.accent, Vector3(-.18, 0, 0))..scale = Vector3.all(.036))
      ..add(part(Trainer._ball, m.accent, Vector3(.18, 0, 0))..scale = Vector3.all(.036));
    root.add(pin);
    lift(0);
  }

  static const count = 16, height = 1.28, _h = height / count;
  final Mats m;
  final double travel;
  final Node root = Node(), pin = Node();
  final _plates = <Node>[];
  double _pin = 3, _t = 0;

  /// The plate the pin is in, counted from the top, may be between two while it moves.
  double get level => _pin;
  set level(double v) {
    _pin = v.clamp(0, count - 1).toDouble();
    lift(_t);
  }

  void lift(double t) {
    _t = t;
    final sel = _pin.round();
    for (var i = 0; i < count; i++) {
      _plates[i].position = Vector3(0, .05 + height - (i + .5) * _h + (i <= sel ? t * travel : 0), 0);
    }
    pin.position = Vector3(0, .05 + height - (_pin + .5) * _h + t * travel, 0);
  }
}
