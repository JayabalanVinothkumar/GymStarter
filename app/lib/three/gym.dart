/// A small gym for the day-one walk. The camera moves to the place each step talks about.
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart' show MeshGeometry, PhysicallyBasedMaterial, PlaneGeometry, TextureTransform, UnlitMaterial;
import 'package:vector_math/vector_math.dart' show Vector2;

import 'figure.dart';
import 'kit.dart';
import 'surface.dart';
import 'trainer.dart';
import 'view.dart';

class GymShow extends Show {
  GymShow(this._step, {this.who = Who.man});
  final Who who;
  int _step;
  set step(int v) => _step = v;

  final _turn = Turn();
  Shot? _cam;
  final _people = <Trainer>[];
  final _door = Node(), _locker = Node();
  double _open = 0;

  @override
  Future<void> load() => Body.load(who);
  @override
  bool get loaded => Body.ready(who);

  @override
  void build() {
    final m = mats, wall = paint(const Color(0xFFDDE2E4), rough: .9, on: Grain.rubber, size: 3), floor = paint(const Color(0xFFFFFFFF), rough: .85, on: Grain.rubber, size: 3);
    floor
      ..baseColorTexture = Looks.floor
      ..baseColorTextureTransform = TextureTransform(scale: Vector2.all(.4));
    final lane = paint(const Color(0xFF8D9296), rough: .8, on: Grain.rubber);
    void put(MeshPart p, double x, double y, double z) => scene.add(part(p.$1, p.$2, v3(x, y, z)));
    put((roundBox(16, .1, 10, .02), floor), 0, -.05, 0);
    put((roundBox(16, .012, 1.5, .004), lane), 0, .004, 1.1); // the aisle
    put((roundBox(16, 3.4, .1, .02), wall), 0, 1.7, -5);
    put((roundBox(.1, 3.4, 10, .02), wall), -8, 1.7, 0);
    put((roundBox(.1, 3.4, 10, .02), wall), 8, 1.7, 0);
    put((roundBox(16, .16, .04, .01), m.accent), 0, 2.72, -4.93);
    // windows
    final sky = UnlitMaterial()..baseColorFactor = const Color(0xFFF6FBFD).toLinearRgba();
    for (var i = 0; i < 4; i++) {
      scene.add(Node(mesh: Mesh(PlaneGeometry(width: 2.6, depth: 1.5), sky))
        ..position = v3(-5.4 + i * 3.6, 1.75, -4.94)
        ..rotation = Quaternion.axisAngle(v3(1, 0, 0), math.pi / 2));
    }

    // front desk
    put((roundBox(2.4, 1.05, .7, .05), m.frame), -5.6, .525, 3.1);
    put((roundBox(2.5, .06, .8, .02), m.rubber), -5.6, 1.08, 3.1);
    put((roundBox(2.42, .22, .72, .03), m.accent), -5.6, .62, 3.1);
    put((roundBox(.5, .34, .03, .01), m.rubber), -5.1, 1.32, 3.05);
    put((roundBox(.06, .12, .06, .01), m.darkSteel), -5.1, 1.14, 3.05);
    for (var i = 0; i < 3; i++) {
      put((lathe([(0, 0), (.05, 0), (.056, .008), (.056, .2), (.034, .235), (.04, .245), (.04, .29), (0, .29)]), i == 1 ? m.accent : m.steel), -6.4 + i * .16, 1.11, 3.0);
    }

    // lockers along the left wall
    final box = roundBox(.5, .92, .46, .015), front = roundBox(.02, .88, .43, .008), knob = roundBox(.03, .09, .03, .008);
    for (var i = 0; i < 9; i++) {
      for (var j = 0; j < 2; j++) {
        final z = -4.4 + i * .48, y = .5 + j * .94, mine = i == 5 && j == 1;
        if (!mine) {
          put((box, m.frame), -7.65, y, z);
          put((front, (i + j) % 4 == 0 ? m.accent : m.chalk), -7.39, y, z);
          put((knob, m.darkSteel), -7.37, y, z + .16);
        } else {
          put((roundBox(.04, .92, .46, .01), m.rubber), -7.88, y, z);
          for (final s in [-.22, .22]) {
            put((roundBox(.5, .92, .02, .008), m.frame), -7.65, y, z + s);
            put((roundBox(.5, .02, .46, .008), m.frame), -7.65, y + s * 2.05, z);
          }
          _locker.position = v3(-7.39, y, z - .22);
          _locker
            ..add(part(front, m.accent, v3(0, 0, .22)))
            ..add(part(knob, m.steel, v3(.02, 0, .38)));
          scene.add(_locker);
          put((roundBox(.3, .3, .34, .08), m.rubber), -7.64, y - .27, z);
        }
      }
    }
    put((roundBox(.4, .08, 2.6, .03), m.pad), -6.4, .46, -2.3);
    for (final z in [-3.3, -1.3]) {
      put((roundBox(.3, .42, .06, .02), m.frame), -6.4, .21, z);
    }

    // machines, each with someone training
    void station(String id, double x, double z, double turn) {
      final t = Trainer(m, id, who: Who.values[_people.length % 2], far: true)
        ..root.position = v3(x, 0, z)
        ..root.rotation = Quaternion.axisAngle(v3(0, 1, 0), turn);
      _people.add(t);
      scene.add(t.root);
    }

    station('walk', -3.4, -3.2, math.pi / 2);
    station('chestpress', .1, -2.6, 0);
    station('legpress', 4.2, -2.6, 0);
    station('row', 4.4, 3.4, math.pi);
    station('bike', -1.6, -3.3, math.pi / 2);

    // dumbbell rack and mats
    for (final y in [.45, .85]) {
      put((roundBox(2.6, .05, .36, .02), m.frame), 0, y, 4.2);
    }
    for (final x in [-1.25, 1.25]) {
      put((roundBox(.07, .95, .4, .02), m.frame), x, .475, 4.2);
    }
    for (var i = 0; i < 6; i++) {
      scene.add(dumbbell(m, 2.0 + i * 2)..position = v3(-1.0 + i * .4, .97, 4.2));
      scene.add(dumbbell(m, 14.0 + i * 2)..position = v3(-1.0 + i * .4, .58, 4.2));
    }
    put((roundBox(1.8, .04, .7, .015), m.accent), -2.6, .025, 3.4);
    put((roundBox(1.8, .04, .7, .015), m.pad), -2.6, .025, 4.3);

    // the way out
    put((roundBox(.06, 2.5, 1.5, .01), m.rubber), 7.94, 1.25, 1.1);
    scene.add(Node(mesh: Mesh(PlaneGeometry(width: 2.3, depth: 1.3), sky))
      ..position = v3(7.9, 1.2, 1.1)
      ..rotation = Quaternion.axisAngle(v3(0, 0, 1), math.pi / 2));
    _door.position = v3(7.86, 1.2, .45);
    _door
      ..add(part(roundBox(.05, 2.3, 1.3, .02), m.accent, v3(0, 0, .65)))
      ..add(part(roundBox(.08, .3, .04, .015), m.steel, v3(-.06, 0, 1.15)));
    scene.add(_door);
    tick(0, 0);
  }

  static const _shots = [
    Shot(-5.6, .95, 3.0, dist: 4.4, yaw: .35, lift: .2),
    Shot(-7.4, 1.25, -2.0, dist: 3.6, yaw: 1.15, lift: .12),
    Shot(-.4, .7, 0, dist: 15, yaw: .3, lift: .52),
    Shot(-3.4, .95, -3.2, dist: 4.4, yaw: .75, lift: .18),
    Shot(1.0, .8, -2.6, dist: 3.4, yaw: .95, lift: .14),
    Shot(.4, .8, -2.6, dist: 4.4, yaw: .55, lift: .16),
    Shot(4.7, .75, -2.6, dist: 4.9, yaw: .5, lift: .2),
    Shot(4.1, .7, 3.4, dist: 4.6, yaw: 2.6, lift: .24),
    Shot(-2.6, .3, 3.7, dist: 5.4, yaw: .7, lift: .5),
    Shot(7.2, 1.15, 1.1, dist: 5.6, yaw: -1.25, lift: .12),
  ];

  @override
  void drag(double dx, double dy) => _turn.drag(dx * .5);
  @override
  void release(double vx) => _turn.release(vx * .4);

  @override
  void tick(double time, double dt) {
    _turn.tick(dt, home: true);
    for (final (i, p) in _people.indexed) {
      final c = (time + i * 1.3) % 4.4;
      final t = p.cyclic ? .5 - .5 * math.cos(c / 4.4 * 8 * math.pi) : c < 1.2 ? smooth(c / 1.2) : c < 1.8 ? 1.0 : c < 3.8 ? 1 - smooth((c - 1.8) / 2) : 0.0;
      p.pose(still ? .7 : t);
      if (!still) p.run(time);
    }
    _open = still ? (_step == 1 ? 1 : 0) : damp(_open, _step == 1 || _step == 9 ? 1 : 0, 3, dt);
    _locker.rotation = Quaternion.axisAngle(v3(0, 1, 0), _step == 9 ? 0 : _open * 1.7);
    _door.rotation = Quaternion.axisAngle(v3(0, 1, 0), _step == 9 ? -_open * 1.1 : 0);
    final goal = _shots[_step];
    _cam = _cam == null || still ? goal : _cam!.mix(goal, 1 - math.exp(-2.6 * dt));
  }

  @override
  Shot get shot => _cam!.turned(_turn.angle.clamp(-.9, .9));
}

typedef MeshPart = (MeshGeometry, PhysicallyBasedMaterial);
