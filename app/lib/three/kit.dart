/// Shapes and materials shared by every 3D scene. Only the trainer's body is a model file, the rest is built in code.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

export 'package:flutter_scene/scene.dart' show Node, Mesh, Scene, SceneView, PerspectiveCamera, ColorToRgba, ColorToLinear;
export 'package:vector_math/vector_math.dart' show Vector3, Quaternion, Matrix3;

const accentColor = Color(0xFFFF4A1C);

Vector3 v3(double x, double y, double z) => Vector3(x, y, z);
double lerp(double a, double b, double t) => a + (b - a) * t;
double smooth(double x) => x <= 0 ? 0 : x >= 1 ? 1 : x * x * (3 - 2 * x);

/// Moves [a] towards [b], reaching most of the way in 1/[speed] seconds whatever the frame rate.
double damp(double a, double b, double speed, double dt) => b + (a - b) * math.exp(-speed * dt);

PhysicallyBasedMaterial paint(Color c, {double metal = 0, double rough = .5}) => PhysicallyBasedMaterial()
  ..setBaseColor(c.toRgba())
  ..metallicFactor = metal
  ..roughnessFactor = rough;

/// A colour without light on it, as in a drawing.
UnlitMaterial flat(Color c) => UnlitMaterial()..setBaseColor(c.toRgba());

/// One set of materials per scene. Nodes share them, which keeps drawing cheap.
class Mats {
  final steel = paint(const Color(0xFFC9CED2), metal: 1, rough: .32);
  final darkSteel = paint(const Color(0xFF5B6166), metal: 1, rough: .42);
  final rubber = paint(const Color(0xFF1C1E20), rough: .62);
  final pad = paint(const Color(0xFF2B2F33), rough: .7);
  final frame = paint(const Color(0xFFECEFF0), rough: .38);
  final accent = paint(accentColor, rough: .42);
  final cover = paint(const Color(0xFFB4BABD), rough: .6);
  final chalk = paint(const Color(0xFFE4E7E8), rough: .6);
}

// ---------- shapes ----------
final _shapes = Expando<_Tris>();
final _rims = <(Geometry, int, int), MeshGeometry>{};
final _ink = flat(const Color(0xFF26282B));

/// Draws a dark edge around every part under [n], like the lines of a drawing: a slightly larger copy, inside out.
void outline(Node n) {
  const d = .0032;
  for (final c in [...n.children]) {
    outline(c);
  }
  final m = n.mesh, g = m?.primitives.first.geometry, t = g == null ? null : _shapes[g];
  if (m == null || t == null) return;
  final s = n.scale;
  final rim = _rims[(g!, (s.x * 1000).round(), (s.z * 1000).round())] ??= () {
    // Edges are crisp, so corners share a place but not a direction. Grow along the sum.
    final sum = <(int, int, int), Vector3>{};
    (int, int, int) key(int k) => ((t.p[k * 3] * 1e4).round(), (t.p[k * 3 + 1] * 1e4).round(), (t.p[k * 3 + 2] * 1e4).round());
    final count = t.p.length ~/ 3;
    for (var k = 0; k < count; k++) {
      (sum[key(k)] ??= Vector3.zero()).add(Vector3(t.n[k * 3], t.n[k * 3 + 1], t.n[k * 3 + 2]));
    }
    final p = Float32List(count * 3);
    for (var k = 0; k < count; k++) {
      final q = sum[key(k)]!.normalized();
      p
        ..[k * 3] = t.p[k * 3] + q.x * d / s.x
        ..[k * 3 + 1] = t.p[k * 3 + 1] + q.y * d / s.y
        ..[k * 3 + 2] = t.p[k * 3 + 2] + q.z * d / s.z;
    }
    return MeshGeometry.fromArrays(positions: p, normals: Float32List.fromList(t.n), indices: t.i.reversed.toList());
  }();
  n.add(Node(mesh: Mesh(rim, _ink))..shadowCastingMode = ShadowCastingMode.off);
}

class _Tris {
  final p = <double>[], n = <double>[];
  final i = <int>[];
  int v(Vector3 a, Vector3 b) {
    p.addAll([a.x, a.y, a.z]);
    n.addAll([b.x, b.y, b.z]);
    return p.length ~/ 3 - 1;
  }

  /// Adds a triangle and turns it so its front faces along the normals.
  void tri(int a, int b, int c) {
    Vector3 at(List<double> l, int k) => Vector3(l[k * 3], l[k * 3 + 1], l[k * 3 + 2]);
    final face = (at(p, b) - at(p, a)).cross(at(p, c) - at(p, a));
    if (face.length2 < 1e-14) return;
    i.addAll(face.dot(at(n, a) + at(n, b) + at(n, c)) >= 0 ? [a, b, c] : [a, c, b]);
  }

  MeshGeometry build() {
    final g = MeshGeometry.fromArrays(positions: Float32List.fromList(p), normals: Float32List.fromList(n), indices: i);
    _shapes[g] = this;
    return g;
  }
}

/// A box with rounded edges.
MeshGeometry roundBox(double w, double h, double d, [double r = .02]) {
  r = math.min(r, math.min(w, math.min(h, d)) / 2 - 1e-4);
  final t = _Tris(), half = [w / 2, h / 2, d / 2];
  List<double> cuts(double x) => [-x, -x + r * .45, -x + r, x - r, x - r * .45, x];
  for (var axis = 0; axis < 3; axis++) {
    final a = (axis + 1) % 3, b = (axis + 2) % 3, us = cuts(half[a]), vs = cuts(half[b]);
    for (final side in [-1.0, 1.0]) {
      final ids = [
        for (final u in us)
          [
            for (final v in vs)
              () {
                final q = Vector3.zero()
                  ..[axis] = half[axis] * side
                  ..[a] = u
                  ..[b] = v;
                final inner = Vector3(
                  q.x.clamp(-half[0] + r, half[0] - r),
                  q.y.clamp(-half[1] + r, half[1] - r),
                  q.z.clamp(-half[2] + r, half[2] - r),
                );
                final n = (q - inner)..normalize();
                return t.v(inner + n * r, n);
              }(),
          ],
      ];
      for (var i = 0; i < 5; i++) {
        for (var j = 0; j < 5; j++) {
          t
            ..tri(ids[i][j], ids[i + 1][j], ids[i + 1][j + 1])
            ..tri(ids[i][j], ids[i + 1][j + 1], ids[i][j + 1]);
        }
      }
    }
  }
  return t.build();
}

/// Spins a profile of (radius, height) points around the y axis. Each step of the profile stays crisp.
MeshGeometry lathe(List<(double, double)> profile, {int segments = 40}) {
  final t = _Tris();
  for (var k = 0; k + 1 < profile.length; k++) {
    final (r0, y0) = profile[k];
    final (r1, y1) = profile[k + 1];
    final nl = math.sqrt(math.pow(y1 - y0, 2) + math.pow(r1 - r0, 2));
    if (nl < 1e-6) continue;
    final nr = (y1 - y0) / nl, ny = -(r1 - r0) / nl;
    int? pa, pb;
    for (var s = 0; s <= segments; s++) {
      final a = s / segments * 2 * math.pi, c = math.cos(a), z = math.sin(a);
      final n = Vector3(nr * c, ny, nr * z);
      final i0 = t.v(Vector3(r0 * c, y0, r0 * z), n), i1 = t.v(Vector3(r1 * c, y1, r1 * z), n);
      if (pa != null) {
        t
          ..tri(pa, pb!, i1)
          ..tri(pa, i1, i0);
      }
      pa = i0;
      pb = i1;
    }
  }
  return t.build();
}

/// One cross-section of a body part: height, radius front to back, radius side to side, shift to the front.
typedef Ring = (double y, double rx, double rz, double ox);

/// A smooth skin through [rings], from angle [a0] to [a1]. Angle 0 is the front (+x), 90 degrees is +z.
MeshGeometry skin(List<Ring> rings, {double a0 = -math.pi, double a1 = math.pi, int segments = 20, int fine = 3}) {
  // Catmull-Rom between the rings, so a few of them already give a soft shape.
  double cr(double a, double b, double c, double d, double t) =>
      .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
  final rs = <Ring>[];
  for (var k = 0; k + 1 < rings.length; k++) {
    final a = rings[math.max(0, k - 1)], b = rings[k], c = rings[k + 1], d = rings[math.min(rings.length - 1, k + 2)];
    for (var f = 0; f < fine; f++) {
      final t = f / fine;
      rs.add((
        cr(a.$1, b.$1, c.$1, d.$1, t),
        math.max(.001, cr(a.$2, b.$2, c.$2, d.$2, t)),
        math.max(.001, cr(a.$3, b.$3, c.$3, d.$3, t)),
        cr(a.$4, b.$4, c.$4, d.$4, t),
      ));
    }
  }
  rs.add(rings.last);
  Vector3 at(int k, double a) {
    final r = rs[k];
    return Vector3(r.$4 + r.$2 * math.cos(a), r.$1, r.$3 * math.sin(a));
  }

  final t = _Tris(), ids = <List<int>>[];
  for (var k = 0; k < rs.length; k++) {
    ids.add([
      for (var s = 0; s <= segments; s++)
        () {
          final a = lerp(a0, a1, s / segments);
          final up = at(math.min(k + 1, rs.length - 1), a) - at(math.max(k - 1, 0), a);
          final round = at(k, a + .02) - at(k, a - .02);
          var n = up.cross(round);
          final out = Vector3(math.cos(a), 0, math.sin(a));
          if (n.length2 < 1e-16) n = out;
          if (n.dot(out) < 0) n = -n;
          return t.v(at(k, a), n..normalize());
        }(),
    ]);
  }
  for (var k = 0; k + 1 < rs.length; k++) {
    for (var s = 0; s < segments; s++) {
      t
        ..tri(ids[k][s], ids[k + 1][s], ids[k + 1][s + 1])
        ..tri(ids[k][s], ids[k + 1][s + 1], ids[k][s + 1]);
    }
  }
  return t.build();
}

// ---------- nodes ----------
Node part(MeshGeometry g, Material m, [Vector3? at]) => Node(mesh: Mesh(g, m))..position = at ?? Vector3.zero();

final _rodGeo = Expando<MeshGeometry>();

/// A round bar of length 1 along y. Place it with [between].
Node rod(PhysicallyBasedMaterial m, double r) {
  final g = _rodGeo[m] ??= lathe([(0, -.5), (1, -.5), (1, .5), (0, .5)], segments: 14);
  return Node(mesh: Mesh(g, m))..scale = Vector3(r, 1, r);
}

/// Turns the axes of a node: y along [y], x as close as possible to [x].
Quaternion axes(Vector3 y, Vector3 x) {
  final yn = y.normalized();
  var xn = x - yn * x.dot(yn);
  if (xn.length2 < 1e-8) xn = yn.cross(Vector3(0, 0, 1));
  if (xn.length2 < 1e-8) xn = Vector3(1, 0, 0);
  xn.normalize();
  return Quaternion.fromRotation(Matrix3.columns(xn, yn, xn.cross(yn)));
}

void between(Node rod, Vector3 a, Vector3 b) {
  final d = b - a, s = rod.scale;
  rod
    ..position = (a + b) * .5
    ..rotation = axes(d, Vector3(1, 0, .01))
    ..scale = Vector3(s.x, math.max(d.length, 1e-4), s.z);
}

/// A weight plate lying flat, axis along y. [r] is the radius, [h] the thickness.
Node plate(Mats m, double r, double h, {bool bright = false}) {
  final face = bright ? m.accent : m.rubber, trim = bright ? m.rubber : m.accent, b = h / 2;
  List<(double, double)> half(double s) => [
    (r * .20, s * b * .55),
    (r * .62, s * b * .55),
    (r * .68, s * b),
    (r * .94, s * b),
    (r, s * b * .78),
  ];
  return Node()
    ..add(part(lathe([...half(-1), ...half(1).reversed], segments: 56), face))
    ..add(part(lathe([(r * .20, -b * .8), (r * .20, b * .8), (r * .105, b * .8), (r * .105, -b * .8), (r * .20, -b * .8)]), m.steel))
    ..add(part(lathe([(r * .745, b * 1.015), (r * .70, b * 1.015)], segments: 56), trim))
    ..add(part(lathe([(r * .70, -b * 1.015), (r * .745, -b * 1.015)], segments: 56), trim))
    ..add(_grips(r, h, trim));
}

/// Three hand grips, so you can see a plate turn.
Node _grips(double r, double h, PhysicallyBasedMaterial m) {
  final n = Node(), g = roundBox(r * .34, h * .66, r * .1, r * .04);
  for (var i = 0; i < 3; i++) {
    final a = i * math.pi * 2 / 3;
    n.add(part(g, m, Vector3(math.sin(a) * r * .43, 0, math.cos(a) * r * .43))..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), a));
  }
  return n;
}

/// A hex-free round dumbbell along z, sized for [kg].
Node dumbbell(Mats m, [double kg = 8]) {
  final n = Node();
  n.add(rod(m.steel, .014)..rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0))..scale = Vector3(.014, .2, .014));
  final r = .042 + .0045 * math.min(kg, 14), h = .045 + .0028 * math.min(kg, 18);
  for (final s in [-1.0, 1.0]) {
    final head = Node()
      ..rotation = axes(Vector3(0, 0, s), Vector3(1, 0, 0))
      ..position = Vector3(0, 0, s * (.07 + h / 2));
    head
      ..add(part(lathe([(0, -h / 2), (r * .86, -h / 2), (r, -h / 2 + .008), (r, h / 2 - .008), (r * .86, h / 2), (0, h / 2)]), m.rubber))
      ..add(part(lathe([(r * .62, h / 2 + .001), (r * .45, h / 2 + .001)]), m.accent));
    n.add(head);
  }
  return n;
}

/// Light with a soft contact shadow, on a see-through background.
Scene studio({double shadowRange = 9}) {
  final s = Scene();
  s.directionalLight = DirectionalLight(
    direction: Vector3(-.45, -1, -.5),
    intensity: 2.6,
    castsShadow: true,
    shadowCascadeCount: 1,
    shadowMaxDistance: shadowRange,
    shadowMapResolution: 1024,
    shadowSoftness: .06,
    shadowFilter: DirectionalShadowFilter.bilinearPcf,
    shadowNormalBias: .05,
  );
  s.antiAliasingMode = AntiAliasingMode.msaa; // thin ink lines need smooth edges
  s.renderQuality
    ..minRenderScale = .8
    ..adaptive = true; // fewer pixels on slower phones, so it stays smooth
  return s;
}

/// The colours for a muscle getting shorter and longer.
const shortenColor = Color(0xFFCF3F38), lengthenColor = Color(0xFF4C6FB5);

/// A flat arrow with an ink edge along [way], seen from the side.
Node arrow(List<Vector3> way, Color color) {
  const w = .021, head = .062, tip = .11;
  // Short moves still get an arrow you can read.
  final span = (way.last - way.first).length, mid = (way.first + way.last) * .5;
  if (span < .3) way = [for (final p in way) mid + (p - mid) * (.3 / span)];
  final total = [for (var i = 1; i < way.length; i++) (way[i] - way[i - 1]).length].fold(0.0, (a, b) => a + b);
  Node shape(double grow, double z, Material m) {
    final p = <double>[], n = <double>[], ix = <int>[];
    void v(Vector3 a) {
      p.addAll([a.x, a.y, a.z + z]);
      n.addAll([0, 0, 1]);
    }

    var gone = 0.0, end = way.first, dir = (way[1] - way[0]).normalized();
    final stop = math.max(total - tip, total * .35);
    for (var i = 0; i < way.length; i++) {
      final a = way[math.max(0, i - 1)], b = way[math.min(way.length - 1, i + 1)];
      if (i > 0) gone += (way[i] - way[i - 1]).length;
      if (gone > stop && i > 1) break;
      dir = (b - a).normalized();
      final s = Vector3(-dir.y, dir.x, 0) * (w * (.35 + .65 * gone / total) + grow);
      end = way[i];
      final at = i == 0 ? end - dir * grow : end;
      v(at - s);
      v(at + s);
      final k = p.length ~/ 3 - 4;
      if (k >= 0) ix.addAll([k, k + 1, k + 3, k, k + 3, k + 2]);
    }
    dir = (way.last - end).normalized();
    final s = Vector3(-dir.y, dir.x, 0) * (head + grow * 1.9), k = p.length ~/ 3;
    v(end - dir * grow - s);
    v(end - dir * grow + s);
    v(way.last + dir * grow * 2.2);
    ix.addAll([k, k + 1, k + 2]);
    return part(MeshGeometry.fromArrays(positions: Float32List.fromList(p), normals: Float32List.fromList(n), indices: ix), m)..shadowCastingMode = ShadowCastingMode.off;
  }

  final fill = flat(color)..doubleSided = true;
  return Node()
    ..add(shape(.007, 0, flat(const Color(0xFF26282B))..doubleSided = true))
    ..add(shape(0, .004, fill))
    ..add(shape(0, -.004, fill));
}

/// A floor you only see by the shadow on it.
Node shadowFloor([double size = 8]) => Node(
  mesh: Mesh(PlaneGeometry(width: size, depth: size), ShadowCatcherMaterial(shadowIntensity: .42)),
);
