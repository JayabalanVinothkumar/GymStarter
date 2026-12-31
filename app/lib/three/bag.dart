/// The gym bag. What you still need lies around it, what you have jumps in.
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'kit.dart';
import 'view.dart';

class BagShow extends Show {
  BagShow(this.items, Set<String> have) : _have = {...have};

  /// The must-have items, in list order.
  final List<String> items;
  Set<String> _have;
  final _turn = Turn();
  final _things = <_Thing>[];
  final _bag = Node();
  double _bump = 0;
  late final _cloth = paint(const Color(0xFFC3C9CC), rough: .85, on: Grain.cloth)..doubleSided = true;

  set have(Set<String> v) => _have = {...v};

  @override
  void build() {
    const rx = .27, rz = .47;
    _bag
      ..add(part(skin([(0, .01, .01, 0), (.004, rx * .8, rz * .86, 0), (.05, rx * .96, rz * .97, 0), (.26, rx * 1.04, rz * 1.03, 0), (.46, rx, rz, 0), (.54, rx * .95, rz * .97, 0)], segments: 40), _cloth))
      ..add(part(skin([(.525, rx * .97, rz * .985, 0), (.545, rx * .985, rz * .995, 0), (.56, rx * .95, rz * .97, 0)], segments: 40), mats.accent))
      ..add(part(skin([(.20, rx * 1.045, rz * 1.034, 0), (.23, rx * 1.053, rz * 1.04, 0), (.27, rx * 1.055, rz * 1.042, 0), (.30, rx * 1.048, rz * 1.038, 0)], segments: 40), mats.accent))
      ..add(part(lathe([(.93, 0), (0, 0)]), mats.rubber, v3(0, .36, 0))..scale = v3(rx, 1, rz));
    // Two handles, folded outwards.
    for (final s in [-1.0, 1.0]) {
      Vector3 p(double a) => v3(s * (rx * .93 + math.sin(a) * .13), .49 + math.sin(a) * .2, math.cos(a) * .2);
      for (var i = 0; i < 12; i++) {
        final r = rod(mats.accent, .014);
        between(r, p(i / 12 * math.pi), p((i + 1) / 12 * math.pi));
        _bag.add(r);
      }
    }
    scene
      ..add(_bag)
      ..add(shadowFloor(7));
    final loose = items.where((i) => i != 'bag').toList();
    for (final (i, id) in loose.indexed) {
      // On the floor in an arc in front of the bag, in the bag along its length.
      final a = lerp(-1.12, 1.12, loose.length < 2 ? .5 : i / (loose.length - 1));
      final t = _Thing(id, _thing(id), v3(math.cos(a) * .92, 0, math.sin(a) * 1.0), v3(id == 'shoes' ? 0 : i.isEven ? .07 : -.07, .39, lerp(-.27, .27, loose.length < 2 ? .5 : i / (loose.length - 1))), i)
        ..at = _have.contains(id) ? 1 : 0;
      _things.add(t);
      scene.add(t.node);
    }
    tick(0, 0);
  }

  Node _thing(String id) {
    final n = Node(), m = mats, cloth = paint(const Color(0xFFF1F3F4), rough: .95, on: Grain.cloth, size: 1.5);
    switch (id) {
      case 'shoes':
        for (final z in [-.065, .065]) {
          n
            ..add(part(skin([(0, .13, .046, .04), (.03, .135, .05, .04), (.07, .115, .045, .03), (.105, .06, .036, -.03), (.13, .045, .036, -.045)]), m.rubber, v3(0, 0, z)))
            ..add(part(skin([(0, .136, .05, .04), (.022, .14, .053, .04)]), m.accent, v3(0, 0, z)));
        }
      case 'clothes':
        n
          ..add(part(roundBox(.24, .05, .3, .022), m.accent, v3(0, .026, 0)))
          ..add(part(roundBox(.23, .05, .28, .022), m.rubber, v3(0, .077, 0)))
          ..add(part(roundBox(.22, .045, .27, .02), cloth, v3(0, .125, 0)));
      case 'bra':
        n
          ..add(part(roundBox(.18, .04, .22, .018), m.accent, v3(0, .021, 0)))
          ..add(part(roundBox(.17, .035, .2, .016), m.accent, v3(0, .06, 0)));
      case 'towelbig':
        final roll = part(lathe([(0, -.19), (.03, -.19), (.03, -.183), (.055, -.19), (.055, -.183), (.08, -.19), (.095, -.175), (.095, .175), (.08, .19), (.055, .183), (.055, .19), (.03, .183), (.03, .19), (0, .19)]), cloth, v3(0, .095, 0))..rotation = axes(v3(0, 0, 1), v3(1, 0, 0));
        n
          ..add(roll)
          ..add(part(lathe([(.0965, .09), (.0965, .13)]), m.accent, v3(0, .095, 0))..rotation = axes(v3(0, 0, 1), v3(1, 0, 0)));
      case 'lock':
        n.add(part(roundBox(.06, .11, .13, .025), m.accent, v3(0, .055, 0)));
        n.add(part(lathe([(0, 0), (.032, 0), (.032, .008), (0, .008)]), m.steel, v3(.03, .055, 0))..rotation = axes(v3(1, 0, 0), v3(0, 1, 0)));
        Vector3 p(double a) => v3(0, .11 + math.sin(a) * .06, math.cos(a) * .042);
        for (var i = 0; i < 8; i++) {
          final r = rod(m.steel, .011);
          between(r, p(i / 8 * math.pi), p((i + 1) / 8 * math.pi));
          n.add(r);
        }
      case 'bottle':
        n
          ..add(part(lathe([(0, 0), (.05, 0), (.056, .008), (.056, .2), (.034, .235), (.034, .25)]), m.steel))
          ..add(part(lathe([(.04, .245), (.042, .25), (.042, .285), (.03, .295), (0, .295)]), m.accent));
      default: // shower things
        n
          ..add(part(skin([(0, .032, .055, 0), (.01, .034, .058, 0), (.15, .034, .058, 0), (.17, .02, .02, 0)]), m.accent, v3(0, 0, .09)))
          ..add(part(lathe([(0, 0), (.02, 0), (.02, .03), (0, .03)]), m.rubber, v3(0, .17, .09)));
        for (final z in [-.05, -.15]) {
          n.add(part(skin([(0, .125, .042, 0), (.02, .125, .042, 0)]), m.rubber, v3(0, 0, z)));
          n.add(part(lathe([(.95, 0), (0, 0)]), m.rubber, v3(0, .02, z))..scale = v3(.128, 1, .044));
          final strap = [v3(.06, .02, z - .036), v3(.045, .055, z), v3(.06, .02, z + .036)];
          for (var i = 0; i < 2; i++) {
            final r = rod(m.accent, .009);
            between(r, strap[i], strap[i + 1]);
            n.add(r);
          }
        }
    }
    return n;
  }

  @override
  void drag(double dx, double dy) => _turn.drag(dx);
  @override
  void release(double vx) => _turn.release(vx);

  @override
  void tick(double time, double dt) {
    _turn.tick(dt, home: true);
    _bump = damp(_bump, 0, 6, dt);
    final own = _have.contains('bag') || !items.contains('bag');
    _cloth.setBaseColor((own ? const Color(0xFF26292C) : const Color(0xFFC3C9CC)).toRgba());
    for (final t in _things) {
      final goal = _have.contains(t.id) ? 1.0 : 0.0, was = t.at;
      t.at = still ? goal : t.at + (goal - t.at).sign * math.min((goal - t.at).abs(), dt / .75);
      if (was < 1 && t.at == 1 && dt > 0) _bump = 1;
      final e = smooth(t.at);
      t.node
        ..position = t.out + (t.inside - t.out) * e + v3(0, math.sin(e * math.pi) * .62, 0)
        ..rotation = Quaternion.axisAngle(v3(0, 1, 0), .5 + e * 5.2 + t.i) * Quaternion.axisAngle(v3(0, 0, 1), e * (t.id == 'bottle' ? .25 : .5));
    }
    final b = math.sin(_bump * 9) * _bump * .05;
    _bag.scale = v3(1 + b * .6, 1 - b, 1 + b * .6);
  }

  @override
  Shot get shot => Shot(.2, .22, 0, dist: 3.3, yaw: math.pi / 2 + _turn.angle, lift: .5);
}

class _Thing {
  _Thing(this.id, this.node, this.out, this.inside, this.i);
  final String id;
  final Node node;
  final Vector3 out, inside;
  final int i;
  double at = 0;
}
