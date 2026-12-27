/// The exercise stage: the trainer, the weight you choose, and the plate that spins while you rest.
library;

import 'dart:math' as math;

import '../muscles.dart';
import 'kit.dart';
import 'trainer.dart';
import 'view.dart';

enum Spot { move, weight, rest }

class StageShow extends Show {
  StageShow(this.id, {this.step = 1, double weight = 0, this.onWeight}) : _weight = weight;

  final String id;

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
  Map<String, double>? tones;

  /// Looks at the standing body from behind.
  bool back = false;

  Shot? _cam;
  final _rack = Node(), _bells = <int, Node>{};
  late final Node _coin;

  bool get canLift => trainer.stack != null || trainer.hasDumbbells;

  @override
  void build() {
    trainer = Trainer(mats, id);
    if (tones != null) trainer.tones = tones!;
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
    tick(0, 0);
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
    if (scrub != null) {
      at = scrub!;
    } else if (still) {
      at = .85;
    } else if (playing && spot == Spot.move) {
      _phase = (_phase + dt) % 4.4;
      at = trainer.cyclic
          ? .5 - .5 * math.cos(_phase / 4.4 * 8 * math.pi)
          : _phase < 1.2
          ? smooth(_phase / 1.2)
          : _phase < 1.8
          ? 1
          : _phase < 3.8
          ? 1 - smooth((_phase - 1.8) / 2)
          : 0;
    }
    if (spot == Spot.weight) at = damp(at, 0, 8, dt);
    trainer
      ..focus = spot == Spot.move ? focus : null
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

    final goal = _goal();
    _cam = _cam == null || still ? goal : _cam!.mix(goal, 1 - math.exp(-5.5 * dt));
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

  Shot _goal() => switch (spot) {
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
