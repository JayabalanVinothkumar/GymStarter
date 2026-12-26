/// The 3D trainer and the equipment for every exercise.
///
/// Each exercise is two poses drawn from the side. Knees and elbows are solved, so limbs never change length.
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart' show PhysicallyBasedMaterial;

import 'kit.dart';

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
    this.muscles = const {},
    this.view = .62,
    this.zoom = 1,
    this.look = .92,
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
  final Set<String> muscles;

  /// Camera: start angle, distance and height of the point it looks at.
  final double view, zoom, look;
}

const _moves = <String, _Move>{
  'legpress': _Move(
    _Pose((48, 70), (76, 108), (122, 84), (70, 104)),
    _Pose((48, 70), (76, 108), (130, 79), (70, 104)),
    handZ: (.27, .27), muscles: {'quads', 'glutes'}, view: .75, zoom: 1.12, look: .7, //
  ),
  'goblet': _Move(
    _Pose((120, 44), (118, 88), (118, 146), (136, 58)),
    _Pose((128, 72), (98, 112), (118, 146), (146, 86)),
    handZ: (.045, .045), footZ: .19, flare: 35, muscles: {'quads', 'glutes', 'core'}, look: .86, //
  ),
  'stepup': _Move(
    _Pose((104, 56), (102, 98), (136, 126), (98, 98)),
    _Pose((137, 26), (136, 68), (136, 126), (134, 68)),
    foot2: ((102, 146), (122, 118)), handZ: (.24, .24), muscles: {'quads', 'glutes'}, zoom: 1.18, look: 1.05, //
  ),
  'rdl': _Move(
    _Pose((116, 42), (114, 86), (114, 146), (122, 88)),
    _Pose((142, 76), (100, 88), (114, 146), (138, 120)),
    handZ: (.2, .2), muscles: {'hams', 'glutes', 'back'}, view: .5, look: .86, //
  ),
  'bridge': _Move(
    _Pose((66, 132), (110, 134), (146, 140), (104, 138), (48, 132)),
    _Pose((66, 132), (106, 112), (146, 140), (104, 138), (48, 132)),
    handZ: (.27, .27), footZ: .13, muscles: {'glutes', 'hams'}, zoom: .92, look: .35, //
  ),
  'legcurl': _Move(
    _Pose((82, 52), (86, 98), (149, 104), (104, 92)),
    _Pose((82, 52), (86, 98), (116, 130), (104, 92)),
    handZ: (.24, .24), muscles: {'hams'}, view: .8, look: .75, //
  ),
  'chestpress': _Move(
    _Pose((90, 62), (90, 108), (118, 146), (108, 66)),
    _Pose((90, 62), (90, 108), (118, 146), (133, 66)),
    handZ: (.27, .22), footZ: .17, flare: 55, muscles: {'chest', 'delts', 'triceps'}, view: .85, zoom: 1.08, look: .95, //
  ),
  'pushup': _Move(
    _Pose((128, 58), (96, 92), (48, 132), (150, 96)),
    _Pose((140, 80), (98, 100), (48, 132), (150, 96)),
    knee: 1, handZ: (.25, .25), flare: 40, muscles: {'chest', 'triceps', 'core'}, look: .55, //
  ),
  'row': _Move(
    _Pose((92, 66), (82, 110), (142, 118), (134, 80)),
    _Pose((80, 65), (82, 110), (142, 118), (104, 90)),
    handZ: (.06, .1), flare: 12, muscles: {'back', 'biceps'}, view: .7, zoom: 1.1, look: .7, //
  ),
  'latpull': _Move(
    _Pose((98, 66), (98, 110), (126, 146), (110, 27)),
    _Pose((94, 67), (98, 110), (126, 146), (112, 64)),
    handZ: (.36, .36), footZ: .15, flare: 65, muscles: {'back', 'biceps'}, view: 1, zoom: 1.2, look: 1, //
  ),
  'facepull': _Move(
    _Pose((98, 50), (96, 94), (92, 146), (141, 44)),
    _Pose((96, 50), (96, 94), (92, 146), (114, 38)),
    handZ: (.07, .25), flare: 80, muscles: {'delts', 'back'}, view: .8, zoom: 1.12, look: .9, //
  ),
  'shoulderpress': _Move(
    _Pose((92, 64), (92, 108), (120, 146), (104, 54)),
    _Pose((92, 64), (92, 108), (120, 146), (98, 22)),
    handZ: (.28, .24), footZ: .17, flare: 60, muscles: {'delts', 'triceps'}, view: .85, zoom: 1.14, look: .92, //
  ),
  'curl': _Move(
    _Pose((116, 42), (114, 86), (114, 146), (122, 85)),
    _Pose((116, 42), (114, 86), (114, 146), (134, 48)),
    muscles: {'biceps'}, view: .8, //
  ),
  'pushdown': _Move(
    _Pose((110, 44), (104, 88), (104, 146), (131, 58)),
    _Pose((110, 44), (104, 88), (104, 146), (122, 86)),
    handZ: (.12, .12), muscles: {'triceps'}, view: .45, zoom: 1.2, look: .98, //
  ),
  'calf': _Move(
    _Pose((112, 42), (112, 86), (112, 146), (138, 72)),
    _Pose((112, 26), (112, 70), (112, 129), (138, 66)),
    toe: (126, 134), muscles: {'calves'}, view: .4, zoom: 1.1, look: 1, //
  ),
  'deadbug': _Move(
    _Pose((82, 132), (126, 134), (166, 104), (82, 90), (64, 132)),
    _Pose((82, 132), (126, 134), (186, 126), (42, 112), (64, 132)),
    foot2: ((166, 104), (166, 104)), hand2: ((82, 90), (82, 90)), handZ: (.17, .17),
    muscles: {'core'}, zoom: 1, look: .4, //
  ),
  'plank': _Move(
    _Pose((142, 112), (98, 122), (38, 136), (164, 138), (160, 104)),
    _Pose((142, 111), (98, 119), (38, 136), (164, 138), (160, 103)),
    knee: 1, elbowAt: (142, 138), handZ: (.15, .15), footZ: .08, muscles: {'core'}, look: .3, //
  ),
  'balance': _Move(
    _Pose((116, 42), (116, 86), (116, 146), (118, 86)),
    _Pose((116, 42), (116, 86), (116, 146), (146, 66)),
    foot2: ((116, 146), (128, 116)), handZ: (.24, .26), footZ: .07, muscles: {'calves', 'glutes'}, //
  ),
  'walk': _Move(
    _Pose((110, 40), (106, 84), (128, 142), (126, 76)),
    _Pose((110, 40), (106, 84), (86, 138), (94, 78)),
    foot2: ((86, 138), (128, 142)), hand2: ((94, 78), (126, 76)), footZ: .08, muscles: {'quads', 'calves'}, //
  ),
  'bike': _Move(
    _Pose((112, 48), (92, 88), (118, 138), (148, 74)),
    _Pose((112, 48), (92, 88), (118, 112), (148, 74)),
    foot2: ((118, 112), (118, 138)), footZ: .12, muscles: {'quads', 'calves'}, look: .85, //
  ),
  'cross': _Move(
    _Pose((112, 38), (110, 82), (134, 134), (142, 62)),
    _Pose((112, 38), (110, 82), (88, 134), (126, 76)),
    foot2: ((88, 134), (134, 134)), hand2: ((126, 76), (142, 62)), muscles: {'quads', 'glutes'}, //
  ),
};

bool hasMove(String id) => _moves.containsKey(id);

const _u = 1 / 70, _leg = 30.5 * _u, _arm = 22 * _u;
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
  Trainer(this.m, this.id) : _mv = _moves[id]! {
    _buildBody();
    root.add(_gear);
    _buildGear();
    pose(0);
  }

  final Mats m;
  final String id;
  final _Move _mv;
  final Node root = Node();
  final Node _gear = Node();
  final _updates = <_Update>[];
  final _now = _Now();

  double get view => _mv.view;
  double get zoom => _mv.zoom;
  double get look => _mv.look;

  /// Machines are wide, so the camera aims between the trainer and the stack.
  double get pan => stack == null ? 0 : .42;

  // ---------- body ----------
  late final _muscle = {
    for (final k in _mv.muscles) k: paint(const Color(0xFFE4E7E8), rough: .45),
  };
  PhysicallyBasedMaterial _mat(String muscle) => _muscle[muscle] ?? m.chalk;

  final _torso = Node(), _head = Node(), _neck = Node();
  late final List<_Limb> _legs, _arms;

  void _buildBody() {
    const pi = math.pi, len = 44 * _u;
    Ring at(double t, double rx, double rz, [double ox = 0]) => (t * len, rx, rz, ox);
    final lower = [at(-.16, .062, .10), at(-.08, .098, .142), at(.05, .11, .155), at(.2, .1, .14)];
    final mid = [at(.2, .1, .14), at(.38, .092, .128, .004), at(.55, .104, .142, .006)];
    final upper = [at(.55, .104, .142, .006), at(.74, .122, .165, .008), at(.9, .108, .168), at(1.02, .066, .12, -.008), at(1.1, .036, .05, -.01)];
    Node panel(List<Ring> r, double a0, double a1, PhysicallyBasedMaterial mat) =>
        part(skin(r, a0: a0, a1: a1), mat);
    _torso
      ..add(panel(lower, -pi, pi, m.rubber))
      ..add(panel(mid, -pi / 2, pi / 2, _mat('core')))
      ..add(panel(mid, pi / 2, 3 * pi / 2, _mat('back')))
      ..add(panel(upper, -pi / 2, pi / 2, _mat('chest')))
      ..add(panel(upper, pi / 2, 3 * pi / 2, _mat('back')));
    for (final z in [-1.0, 1.0]) {
      _torso.add(
        part(skin([(-.1, .02, .02, 0), (-.065, .06, .062, 0), (0, .08, .078, 0), (.06, .064, .064, 0), (.1, .02, .02, 0)]),
            _muscle['glutes'] ?? m.rubber, Vector3(-.038, -.025, z * .072)),
      );
    }
    _head
      ..add(part(skin([(-.135, .02, .02, .02), (-.11, .06, .05, .018), (-.02, .093, .074, .004), (.06, .095, .078, -.004), (.115, .058, .05, -.004), (.13, .008, .008, -.004)], fine: 4), m.chalk))
      ..add(part(skin([(.028, .1, .083, -.004), (.05, .102, .084, -.004), (.062, .098, .082, -.004)]), m.accent));
    _neck.add(part(skin([(0, .05, .052, 0), (.5, .042, .044, 0), (1, .046, .046, 0)]), m.rubber));

    _legs = [
      for (final _ in [1, -1])
        _Limb(
          root,
          // Rings run from the lower end (0) to the upper end (length).
          upper: [
            (0, .052, .05, 0), (.08, .058, .054, .006), (.22, .078, .07, .008), (.34, .088, .08, .004), (_leg, .07, .072, 0), //
          ],
          lower: [(0, .034, .034, 0), (.1, .037, .036, -.004), (.27, .058, .052, -.016), (.36, .055, .05, -.008), (_leg, .044, .046, 0)],
          front: (_mat('quads'), m.chalk),
          back: (_mat('hams'), _mat('calves')),
          joint: (m.rubber, .053),
          top: null,
        ),
    ];
    _arms = [
      for (final _ in [1, -1])
        _Limb(
          root,
          upper: [(0, .036, .035, 0), (.1, .047, .042, .003), (.2, .05, .046, .002), (_arm, .046, .046, 0)],
          lower: [(0, .025, .029, 0), (.12, .034, .034, 0), (.24, .042, .04, 0), (_arm, .035, .035, 0)],
          front: (_mat('biceps'), m.chalk),
          back: (_mat('triceps'), m.chalk),
          joint: (m.rubber, .038),
          top: (_mat('delts'), .073),
        ),
    ];
    for (final l in _legs) {
      l.end.add(
        // A shoe, sole down (-y), toe forward (+x).
        part(skin([(-.052, .115, .042, .045), (-.044, .12, .046, .045), (-.01, .105, .043, .038), (.022, .06, .036, .004), (.05, .036, .034, -.006)]), m.rubber),
      );
      l.end.add(part(skin([(-.062, .117, .043, .045), (-.05, .122, .047, .045)]), m.accent));
      l.end.add(part(lathe([(0, -.0621), (.1, -.0621)], segments: 24), m.accent, Vector3(.045, 0, 0))..scale = Vector3(1.15, 1, .42));
    }
    for (final a in _arms) {
      a.end.add(part(skin([(-.1, .012, .02, .006), (-.08, .03, .034, .006), (-.035, .034, .038, .002), (.01, .025, .029, 0)]), m.rubber));
    }
    root
      ..add(_torso)
      ..add(_head)
      ..add(_neck);
  }

  /// Puts everything where it is at [t], from 0 (start) to 1 (end of the effort).
  void pose(double t) {
    final a = _mv.a, b = _mv.b;
    final s = _mix(a.s, b.s, t), h = _mix(a.h, b.h, t), f = _mix(a.f, b.f, t), w = _mix(a.w, b.w, t);
    final hip = _at(h), sho = _at(s), up = sho - hip, len = up.length;
    final front = Vector3(up.y, -up.x, 0)..normalize(), upN = up / len;
    _torso
      ..position = hip
      ..rotation = axes(up, front)
      ..scale = Vector3(1, len / (44 * _u), 1);

    final lying = a.head != null;
    final Vector3 head = lying ? _at(_mix(a.head!, b.head!, t)) : sho + upN * .262 + front * .02;
    final toHead = head - sho;
    _head
      ..position = head
      ..rotation = lying ? axes(toHead, front) : axes(upN * .75 + Vector3(0, .25, 0), front + Vector3(.35, 0, 0));
    final base = sho + upN * .03;
    _neck
      ..position = base
      ..rotation = axes(head - base, front)
      ..scale = Vector3(1, math.max(.05, (head - base).length - .1), 1);

    final f2 = _mv.foot2 == null ? f : _mix(_mv.foot2!.$1, _mv.foot2!.$2, t);
    final w2 = _mv.hand2 == null ? w : _mix(_mv.hand2!.$1, _mv.hand2!.$2, t);
    final hz = lerp(_mv.handZ.$1, _mv.handZ.$2, t), n = _now..t = t;
    for (final (i, z) in const [1.0, -1.0].indexed) {
      final ft = i == 0 ? f : f2, hd = i == 0 ? w : w2;
      // legs
      final hipJ = hip + Vector3(0, 0, z * .085), foot = _at(ft, z * _mv.footZ);
      final bend = _bend(h, ft, _mv.knee) + Vector3(0, 0, z * (_mv.footZ - .1) * 2.2);
      final ankle = _legs[i].solve(hipJ, foot, _leg, bend, bend);
      Vector3 sole, toeDir;
      if (_mv.toe != null) {
        toeDir = _at(_mv.toe!, ankle.z) - ankle;
        sole = Vector3(toeDir.y, -toeDir.x, 0);
      } else {
        (toeDir, sole) = _foot(ankle, i == 1 && _mv.foot2 != null, t);
      }
      _legs[i].end
        ..position = ankle
        ..rotation = axes(-sole, toeDir + Vector3(0, 0, z * (_mv.footZ > .14 ? .3 : .08)));
      // arms
      final shoJ = sho + Vector3(0, 0, z * .192) - upN * .035, hand = _at(hd, z * hz);
      Vector3 wrist;
      if (_mv.elbowAt case final e?) {
        wrist = _arms[i].place(shoJ, _at(e, z * .19), hand, -front);
      } else {
        final fl = _mv.flare * math.pi / 180, inPlane = _bend(s, hd, 1);
        final pole = inPlane * math.cos(fl) + Vector3(0, -.25 * math.sin(fl), z * math.sin(fl));
        wrist = _arms[i].solve(shoJ, hand, _arm, pole, -pole);
      }
      _arms[i].end
        ..position = wrist
        ..rotation = _arms[i].lower.rotation;
      final grip = wrist + (wrist - _arms[i].elbowAt).normalized() * .055;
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
    // Working muscles glow with the effort.
    final glow = .25 + .75 * t;
    for (final x in _muscle.values) {
      x
        ..setBaseColor(Color.lerp(const Color(0xFFE4E7E8), accentColor, glow)!.toRgba())
        ..setEmissiveColor(accentColor.toRgba())
        ..emissiveStrength = .10 + .32 * t;
    }
  }

  /// The side a joint between [a] and [b] bends to, in the side view.
  Vector3 _bend(P2 a, P2 b, double side) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2, d = math.max(1e-3, math.sqrt(dx * dx + dy * dy));
    return Vector3(-dy / d * side, -dx / d * side, 0);
  }

  (Vector3, Vector3) _foot(Vector3 ankle, bool far, double t) {
    Vector3 deg(double a) => Vector3(math.cos(a * math.pi / 180), math.sin(a * math.pi / 180), 0);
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
        final sled = _add(Node()..add(part(roundBox(.06, .8, .56, .02), m.accent, Vector3(.09, 0, 0)))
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
        _box(117, 129.6, 58, 2, .58, m.accent, 0, .01);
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
        final roll = _add(part(lathe([(0, -.2), (.055, -.2), (.06, -.19), (.06, .19), (.055, .2), (0, .2)]), m.accent))..rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0));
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
        _box(147, 100, 5, 40, .52, m.accent).rotation = axes(Vector3(.22, 1, 0), Vector3(1, 0, 0));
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
        _box(119, 135.8, 48, 2, .58, m.accent, 0, .01);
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
        final marks = [for (var i = 0; i < 4; i++) part(roundBox(.05, .006, .5, .002), m.accent)];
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
          final pad = _add(part(roundBox(.34, .04, .13, .015), m.accent));
          _updates.add((n) => pad.position = (right ? n.footR : n.footL) + Vector3(.045, -.085, 0));
          _link(m.frame, .02, (n) => ((right ? n.footR : n.footL) + Vector3(-.05, -.12, 0), _at((166, 124), right ? -.1 : .1)));
          _link(m.frame, .02, (n) => ((right ? n.handR : n.handL) + Vector3(0, .1, 0), _at((160, 118), right ? -.22 : .22)));
        }
    }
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
  bool get cyclic => id == 'walk' || id == 'bike' || id == 'cross';
}

/// Two segments with a joint between them.
class _Limb {
  _Limb(
    Node root, {
    required List<Ring> upper,
    required List<Ring> lower,
    required (PhysicallyBasedMaterial, PhysicallyBasedMaterial) front,
    required (PhysicallyBasedMaterial, PhysicallyBasedMaterial) back,
    required (PhysicallyBasedMaterial, double) joint,
    required (PhysicallyBasedMaterial, double)? top,
  }) {
    const h = math.pi / 2;
    void seg(Node n, List<Ring> r, PhysicallyBasedMaterial f, PhysicallyBasedMaterial b) => n
      ..add(part(skin(r, a0: -h, a1: h, segments: 10), f))
      ..add(part(skin(r, a0: h, a1: 3 * h, segments: 10), b));
    seg(this.upper, upper, front.$1, back.$1);
    seg(this.lower, lower, front.$2, back.$2);
    _joint = part(Trainer._ball, joint.$1)..scale = Vector3.all(joint.$2);
    if (top case (final m, final r)) {
      _top = part(Trainer._ball, m)..scale = Vector3(r, r * 1.08, r);
      root.add(_top!);
    }
    for (final n in [this.upper, this.lower, _joint, end]) {
      root.add(n);
    }
  }

  final Node upper = Node(), lower = Node(), end = Node();
  late final Node _joint;
  Node? _top;
  Vector3 elbowAt = Vector3.zero();

  /// Reaches from [a] towards [b] with two segments of [l], bending to [pole]. Returns the end it reached.
  Vector3 solve(Vector3 a, Vector3 b, double l, Vector3 pole, Vector3 front) {
    var d = b - a;
    final max = l * 2 * .995;
    if (d.length > max) d = d.normalized() * max;
    final n = d.normalized(), p = (pole - n * pole.dot(n))..normalize();
    final mid = a + d * .5 + p * math.sqrt(math.max(0, l * l - d.length2 / 4));
    return place(a, mid, a + d, front);
  }

  Vector3 place(Vector3 a, Vector3 mid, Vector3 b, Vector3 front) {
    elbowAt = mid;
    upper
      ..position = mid
      ..rotation = axes(a - mid, front);
    lower
      ..position = b
      ..rotation = axes(mid - b, front);
    _joint.position = mid;
    _top?.position = a;
    return b;
  }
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
