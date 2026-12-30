/// The exercise stage: the trainer, the weight you choose, and the plate that spins while you rest.
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show ValueNotifier;

import '../muscles.dart';
import 'figure.dart';
import 'kit.dart';
import 'trainer.dart';
import 'view.dart';

/// Where to look from.
enum Face { front, side, back }

enum Spot { move, weight, rest }

/// What the working muscles do.
enum Phase { shorten, lengthen, hold }

class StageShow extends Show {
  StageShow(this.id, {this.who = Who.man, this.step = 1, double weight = 0, this.onWeight}) : _weight = weight;

  final String id;

  /// Who shows the exercise.
  final Who who;

  /// The smallest change of weight.
  final double step;
  void Function(double w)? onWeight;

  late final Trainer trainer;
  final _turn = Turn();
  Spot spot = Spot.move;

  /// Set while a finger moves through the rep, null when it plays by itself.
  double? scrub;
  bool playing = true;

  /// Aims at the trainer alone, for the small pictures.
  bool close = false;

  /// How far the rep is, for the slider.
  double at = 0;
  double _phase = 0;

  double _weight;
  double get weight => _weight;
  set weight(double w) {
    _weight = w;
    if (_built) trainer.dumbbellKg = w > 0 ? w : 8;
  }

  double _shown = 0, _pull = 0;
  bool _built = false;

  /// Seconds of rest left.
  double Function()? restLeft;

  /// Shows one muscle alone and moves the camera to it.
  String? focus;

  /// Colours the body by something else than the exercise, by level from 0 to 3.
  Map<String, double>? get tones => _tones;
  Map<String, double>? _tones;
  set tones(Map<String, double>? t) {
    _tones = t;
    if (_built && t != null) trainer.tones = t;
  }

  /// Shows the figure without skin: red muscles, the working ones in gold.
  bool muscleLook = false;

  /// Looks at the standing body from behind.
  bool back = false;

  /// The side the camera looks from, or null for the best view of the exercise.
  Face? get face => _face;
  Face? _face;
  set face(Face? f) {
    _face = f;
    _turn
      ..angle = 0
      ..speed = 0;
  }

  /// How much closer the camera is, from .6 to 1.8.
  double get zoom => _zoom;
  double _zoom = 1;
  set zoom(double z) => _zoom = z.clamp(.6, 1.8);

  /// The muscle under a point of the view, on the standing body. [x] and [y] go from 0 to 1.
  String? muscleAt(double x, double y) {
    final cam = shot.camera(aspect), look = (cam.target - cam.position).normalized();
    final right = look.cross(Vector3(0, 1, 0)).normalized(), up = right.cross(look), t = math.tan(.55 / 2);
    final seen = look.x < 0 ? 1 : -1; // the front of the body is at +x
    String? best;
    var least = .11;
    for (final (id, face, high, wide) in _spots) {
      if (face == -seen) continue;
      for (final s in [-1.0, 1.0]) {
        final d = Vector3(.08 * seen, high, wide * s) - cam.position, depth = d.dot(look);
        final px = .5 + d.dot(right) / (depth * t * aspect) / 2, py = .5 - d.dot(up) / (depth * t) / 2;
        final off = math.sqrt(math.pow((px - x) * aspect, 2) + math.pow(py - y, 2)) * depth * t * 2;
        if (off < least) {
          least = off;
          best = id;
        }
      }
    }
    return best;
  }

  /// Muscles on the standing body: 1 seen from the front, -1 from the back, 0 both, then height and distance from the middle.
  static const _spots = [
    ('chest', 1, 1.36, .09), ('front', 1, 1.44, .19), ('side', 0, 1.42, .24), ('biceps', 1, 1.24, .27), ('forearms', 0, 1.02, .33), //
    ('abs', 1, 1.2, .03), ('abs', 1, 1.08, .03), ('obliques', 1, 1.14, .13), ('hipflexors', 1, .96, .1), ('quads', 1, .78, .13), ('quads', 1, .64, .12), //
    ('adductors', 1, .8, .04), ('shins', 1, .34, .12), ('shins', 1, .24, .12), ('upperback', -1, 1.5, .06), ('upperback', -1, 1.38, .06), ('rear', -1, 1.42, .19), //
    ('triceps', -1, 1.25, .27), ('lats', -1, 1.24, .12), ('lowerback', -1, 1.1, .04), ('glutes', -1, .93, .09), ('hams', -1, .74, .11), ('hams', -1, .62, .11), //
    ('calves', -1, .38, .11), ('calves', -1, .28, .11),
  ];

  /// How fast the rep plays. 1 is a normal, controlled rep.
  double speed = 1;

  /// What the working muscles do right now, for the label on the page.
  ValueNotifier<Phase?> phase = ValueNotifier(null);

  /// The start of the rep as a pale shape behind the trainer, and an arrow for each direction.
  Trainer? _ghost;
  Node? _shorten, _lengthen;

  Shot? _cam;
  final _rack = Node(), _bells = <int, Node>{};
  late final Node _coin;

  bool get canLift => trainer.stack != null || trainer.hasDumbbells;

  @override
  Future<void> load() => Body.load(who);
  @override
  bool get loaded => Body.ready(who);

  @override
  void build() {
    trainer = Trainer(mats, id, who: who);
    if (_tones != null) trainer.tones = _tones!;
    _built = true;
    scene
      ..add(trainer.root)
      ..add(shadowFloor(16));
    _shown = _weight / step;
    weight = _weight;
    if (trainer.hasDumbbells) {
      _rack.position = v3(7, 0, 0);
      for (final (y, z) in [(.62, -.02), (.2, -.12)]) {
        _rack.add(part(roundBox(4.4, .05, .36, .02), mats.frame, v3(0, y, z)));
      }
      for (final x in [-2.0, 2.0]) {
        _rack.add(part(roundBox(.07, .66, .4, .02), mats.frame, v3(x, .33, -.05)));
      }
      scene.add(_rack);
    }
    _coin = Node()..add(plate(mats, .5, .1, bright: true)..rotation = axes(v3(0, 0, 1), v3(1, 0, 0)));
    _coin.position = v3(-7, .5, 0);
    if (id != 'stand') scene.add(_coin);
    if (id != 'stand' && !close && !trainer.cyclic) _buildGuides();
    tick(0, 0);
  }

  void _buildGuides() {
    _ghost = Trainer(mats, id, who: who, far: true, ghost: dark ? const Color(0xFF565D62) : const Color(0xFFD3D8DA));
    scene.add(_ghost!.root);
    if (trainer.holds) return;
    final way = trainer.path();
    if ((way.last - way.first).length < .09) return;
    // Beside the path: above it, or in front of it when it goes up and down.
    final along = (way.last - way.first).normalized();
    var side = Vector3(-along.y, along.x, 0);
    if (along.y.abs() < .5 ? side.y < 0 : side.x < 0) side = -side;
    final line = [for (final p in way) p + side * .2 + v3(0, 0, .06)], back = line.reversed.toList();
    _shorten = arrow(trainer.goesDownFirst ? back : line, shortenColor);
    _lengthen = arrow(trainer.goesDownFirst ? line : back, lengthenColor);
    scene
      ..add(_shorten!)
      ..add(_lengthen!);
  }

  /// Keeps the pale shape behind everything without moving it on the screen: it grows away from the camera.
  void _placeGuides() {
    final on = spot == Spot.move && focus == null;
    _ghost?.root.visible = on;
    _shorten?.visible = on && phase.value == Phase.shorten;
    _lengthen?.visible = on && phase.value == Phase.lengthen;
    if (_ghost == null || !on) return;
    const k = 1.45;
    final eye = shot.camera(aspect).position;
    void grow(Node? n, double k) => n
      ?..position = eye * (1 - k)
      ..scale = Vector3.all(k);
    grow(_ghost!.root, k);
    // The arrows shrink towards the camera, so nothing covers them.
    grow(_shorten, .5);
    grow(_lengthen, .5);
  }

  @override
  void drag(double dx, double dy) {
    if (spot != Spot.weight) return _turn.drag(dx);
    // A stack is dragged up and down, a rack sideways.
    _pull += trainer.stack != null ? dy / 26 : -dx / 58;
    final steps = _pull.truncate();
    if (steps == 0) return;
    _pull -= steps;
    final w = math.max(step, ((_weight / step).round() + steps) * step);
    if (w != _weight) {
      weight = w;
      onWeight?.call(w);
    }
  }

  @override
  void release(double vx) {
    if (spot != Spot.weight) return _turn.release(vx);
    _pull = 0;
  }

  @override
  void tick(double time, double dt) {
    final was = at;
    if (scrub != null) {
      at = scrub!;
    } else if (still) {
      at = .85;
    } else if (playing && spot == Spot.move) {
      _phase = (_phase + dt * speed) % 4.4;
      at = trainer.cyclic
          ? .5 - .5 * math.cos(_phase / 4.4 * 8 * math.pi)
          // Lengthening takes longer than shortening, whichever comes first.
          : trainer.goesDownFirst
          ? (_phase < 2 ? smooth(_phase / 2) : _phase < 2.4 ? 1 : _phase < 3.6 ? 1 - smooth((_phase - 2.4) / 1.2) : 0)
          : _phase < 1.2
          ? smooth(_phase / 1.2)
          : _phase < 1.8
          ? 1
          : _phase < 3.8
          ? 1 - smooth((_phase - 1.8) / 2)
          : 0;
    }
    if (spot == Spot.weight) at = damp(at, 0, 8, dt);
    if (dt > 0 && id != 'stand' && !trainer.cyclic) {
      if (trainer.holds) {
        phase.value = Phase.hold;
      } else if (at != was || phase.value == null) {
        phase.value = (at >= was) != trainer.goesDownFirst ? Phase.shorten : Phase.lengthen;
      }
    }
    trainer
      ..focus = spot == Spot.move ? focus : null
      ..muscleLook = muscleLook
      ..pose(at);
    if (playing && !still && spot == Spot.move) trainer.run(time);
    _turn.tick(dt);

    _shown = still ? _weight / step : damp(_shown, _weight / step, 14, dt);
    // Plate number n from the top weighs n steps. Very heavy choices stay at the bottom plate.
    trainer.stack?.level = _shown - 1;
    if (trainer.hasDumbbells) _placeBells();

    final left = restLeft?.call() ?? 0;
    // A coin on a table: fast at first, facing you when the time is up.
    final turn = still ? 0.0 : math.pow(math.max(0, left), 1.35) * .42;
    _coin.rotation = Quaternion.axisAngle(v3(0, 1, 0), .35 * math.min(1, left / 4) + turn) * Quaternion.axisAngle(v3(1, 0, 0), still ? 0 : .10 * math.min(1, left / 8));

    _coin.visible = spot == Spot.rest || left > 0;
    _rack.visible = spot == Spot.weight || _cam != null && _cam!.x > .6;
    final goal = _goal();
    _cam = _cam == null || still ? goal : _cam!.mix(goal, 1 - math.exp(-5.5 * dt));
    _placeGuides();
  }

  void _placeBells() {
    final mid = _shown.round();
    for (final e in _bells.entries) {
      e.value.visible = (e.key - mid).abs() <= 4;
    }
    for (var i = math.max(1, mid - 4); i <= mid + 4; i++) {
      final n = _bells[i] ??= () {
        final b = dumbbell(mats, i * step);
        _rack.add(b);
        return b;
      }();
      final off = i - _shown, near = math.max(0.0, 1 - off.abs());
      n.position = v3(off * .4, .74 + smooth(near) * .13 + math.min(.03, i * step * .002), .02 + smooth(near) * .2);
    }
  }

  /// Moves the camera to one bone, for checks.
  String? near;

  Shot _goal() {
    final s = _aim();
    if (spot != Spot.move || focus != null || (_face == null && _zoom == 1)) return s;
    final yaw = switch (_face) { Face.front => 1.5, Face.side => .02, Face.back => -1.5, null => s.yaw };
    // From the front the camera aims at the trainer, not at the machine.
    return Shot(_face == null || _face == Face.side ? s.x : 0, s.y, s.z, dist: s.dist / _zoom, yaw: yaw, lift: s.lift);
  }

  Shot _aim() => switch (spot) {
    _ when near != null => () {
      final p = trainer.body.at(near!);
      return Shot(p.x, p.y, p.z, dist: .9, yaw: trainer.view, lift: .2);
    }(),
    Spot.move when focus != null => _near(muscles[focus]!),
    Spot.move when id == 'stand' => Shot(0, trainer.look, 0, dist: 3.75, yaw: back ? -1.45 : trainer.view, lift: .1),
    Spot.move when close => Shot(0, trainer.look, 0, dist: 3.75 * trainer.zoom, yaw: trainer.view, lift: .15),
    Spot.move => Shot(trainer.pan, trainer.look, 0, dist: 4.1 * trainer.zoom, yaw: trainer.view, lift: .15),
    Spot.weight when trainer.stack != null => Shot(trainer.stack!.root.position.x - .12, .68, 0, dist: 3.5, yaw: 1.0, lift: .12),
    Spot.weight => const Shot(7, .76, 0, dist: 2.5, lift: .36),
    Spot.rest => const Shot(-7, .34, 0, dist: 2.9, lift: .1),
  };

  /// Close to a muscle. When the body lies or leans, the camera stays at the side.
  Shot _near(Muscle m) {
    final p = trainer.body.where(focus!), upright = trainer.body.upright;
    return Shot(p.x, p.y, p.z, dist: 2.5, yaw: upright ? m.yaw : trainer.view, lift: upright ? .1 : id == 'plank' || id == 'pushup' ? .03 : .3);
  }

  @override
  Shot get shot => spot == Spot.move ? _cam!.turned(_turn.angle) : _cam!;
}
