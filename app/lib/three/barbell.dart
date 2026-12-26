/// The barbell on the home page. Every workout this week slides one more pair of plates onto it.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;

import 'kit.dart';
import 'view.dart';

class BarbellShow extends Show {
  BarbellShow(this._done, this.goal);

  int _done;
  final int goal;
  final _bar = Node(), _turn = Turn();
  final _pairs = <_Pair>[];
  double _clock = 0, _kick = 0;

  static const _r = [.46, .42, .36, .31, .26, .22];
  int get _count => math.max(goal, math.min(_done, 6));

  @override
  void build() {
    final m = mats, across = axes(v3(1, 0, 0), v3(0, 1, 0));
    final bar = Node()..rotation = across;
    bar
      ..add(part(lathe([(0, -1.28), (.022, -1.28), (.022, 1.28), (0, 1.28)], segments: 20), m.steel))
      ..add(part(lathe([(.0235, -.42), (.0235, -.14)], segments: 20), m.darkSteel))
      ..add(part(lathe([(.0235, .14), (.0235, .42)], segments: 20), m.darkSteel));
    for (final s in [-1.0, 1.0]) {
      bar.add(part(lathe([(0, -.36), (.03, -.36), (.036, -.35), (.036, .34), (.058, .34), (.058, .375), (0, .375)], segments: 24), m.steel)
        ..position = v3(0, s * .93, 0)
        ..rotation = axes(v3(0, -s, 0), v3(1, 0, 0)));
    }
    _bar.add(bar);
    final ghost = paint(const Color(0xFF8D9499), rough: .8);
    for (var i = 0; i < _count; i++) {
      for (final s in [-1.0, 1.0]) {
        final r = _r[i], solid = plate(m, r, .085, bright: i.isEven)..rotation = across;
        final ring = Node()..rotation = across;
        ring.add(part(lathe([for (var k = 0; k <= 8; k++) (r + .006 * math.cos(k * math.pi / 4), .006 * math.sin(k * math.pi / 4))], segments: 64), ghost));
        _bar
          ..add(solid)
          ..add(ring);
        _pairs.add(_Pair(i, s, solid, ring));
      }
    }
    scene
      ..add(_bar)
      ..add(shadowFloor(7)..position = v3(0, -.62, 0));
    tick(0, 0);
  }

  set done(int v) {
    if (v == _done) return;
    _done = v;
  }

  @override
  void drag(double dx, double dy) => _turn.drag(-dx);
  @override
  void release(double vx) => _turn.release(-vx);

  @override
  void tick(double time, double dt) {
    _clock += dt;
    _turn.tick(dt, home: true);
    _kick = damp(_kick, 0, 7, dt);
    for (final p in _pairs) {
      final on = p.i < _done, seat = .60 + p.i * .098;
      // Plates arrive one after the other from the outside.
      final start = .35 + p.i * .32;
      if (still) {
        p.at = on ? 1 : 0;
      } else if (on && _clock > start) {
        final was = p.at;
        p.at = math.min(1, p.at + dt / .42);
        if (was < 1 && p.at == 1) _kick = .05;
      }
      final e = p.at * p.at; // speeds up until it hits the collar
      p.solid
        ..visible = p.at > 0
        ..position = v3(p.side * lerp(2.3, seat, e), 0, 0);
      p.ring
        ..visible = !on
        ..position = v3(p.side * seat, 0, 0);
    }
    final idle = still ? 0.0 : math.sin(time * .7) * .07;
    _bar
      ..rotation = Quaternion.axisAngle(v3(0, 1, 0), -.52 + idle + _turn.angle) * Quaternion.axisAngle(v3(1, 0, 0), _turn.angle * 1.5 + (still ? 0 : time * .12))
      ..position = v3(0, _kick * math.sin(_kick * 60) + (still ? 0 : math.sin(time * 1.1) * .012), 0);
  }

  @override
  Shot get shot => const Shot(0, -.02, 0, dist: 3.45, lift: .2);
}

class _Pair {
  _Pair(this.i, this.side, this.solid, this.ring);
  final int i;
  final double side;
  final Node solid, ring;
  double at = 0;
}
