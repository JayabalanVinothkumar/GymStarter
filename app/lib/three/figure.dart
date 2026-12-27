/// The human figure: real muscle shapes on a skeleton of a few bones.
///
/// The shapes come from BodyParts3D, (c) The Database Center for Life Science, CC BY 4.0. See tool/anatomy.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';

import '../muscles.dart';
import 'kit.dart';

/// Sizes of the figure in metres.
const thighLen = .4654, shinLen = .4013, upperArmLen = .2876, foreArmLen = .2555, trunkLen = .5232, hipHalf = .1, shoulderHalf = .1733;

/// The colours of a muscle by how hard it works: resting, steadying, helping, main.
const muscleTones = [Color(0xFFD8CFCA), Color(0xFFF3C4AE), Color(0xFFFF9468), accentColor];

class Figure {
  /// [far] is a lighter copy for figures in the distance.
  Figure({bool far = false}) : root = (far ? _far : _model)!.clone() {
    void look(Node n) {
      _bones[n.name] = n;
      n.frustumCulled = false; // its limits are those of the standing pose
      if (n.name.startsWith('m_') && n.mesh != null) {
        final part = n.name.substring(2);
        final m = switch (part) {
          'head' || 'hand' => paint(const Color(0xFFE4DEDA), rough: .62),
          'core' => paint(const Color(0xFFB59F96), rough: .8),
          'bone' => paint(const Color(0xFFEFE9DF), rough: .6),
          _ when far => paint(muscleTones[0], rough: .5),
          _ => paint(muscleTones[0], rough: .46)
            ..baseColorTexture = _fibres
            ..normalTexture = _bumps
            ..normalScale = .55,
        };
        if (part != 'head' && part != 'hand' && part != 'core') m.doubleSided = true;
        n.mesh = Mesh.primitives(primitives: [for (final p in n.mesh!.primitives) MeshPrimitive(p.geometry, m)]);
        _skin[part] = m;
      }
      n.children.forEach(look);
    }

    look(root);
  }

  static Node? _model, _far;
  static Texture2D? _fibres, _bumps;
  static Future<void>? _loading;

  /// Reads the model once. Every figure is a copy that shares its shapes.
  static Future<void> load() => _loading ??= () async {
    _makeFibres();
    final both = await Future.wait([Node.fromGlbAsset('assets/body/trainer.glb'), Node.fromGlbAsset('assets/body/trainer_far.glb')]);
    _model = both[0];
    _far = both[1];
  }();

  final Node root;
  final _bones = <String, Node>{};
  final _skin = <String, PhysicallyBasedMaterial>{};

  /// Muscle fibres: fine lines along the muscle, drawn once in code.
  static void _makeFibres() {
    const n = 256;
    final r = math.Random(7), h = Float64List(n * n);
    for (var k = 0; k < 70; k++) {
      final x0 = r.nextDouble() * n, w = 1.2 + r.nextDouble() * 5, a = (r.nextDouble() - .35) * (w / 5), wob = r.nextDouble() * 3, ph = r.nextDouble() * 6.28;
      for (var y = 0; y < n; y++) {
        final x = x0 + math.sin(y / n * 2 * math.pi + ph) * wob;
        for (var i = (x - 3 * w).floor(); i <= x + 3 * w; i++) {
          final d = (i - x) / w;
          h[y * n + i % n] += a * math.exp(-d * d);
        }
      }
    }
    final col = Uint8List(n * n * 4), nor = Uint8List(n * n * 4);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final i = (y * n + x) * 4, v = h[y * n + x], dx = (h[y * n + (x + 1) % n] - h[y * n + (x + n - 1) % n]) * .9, dy = (h[(y + 1) % n * n + x] - h[(y + n - 1) % n * n + x]) * .9;
        final c = (236 + v * 26).clamp(190, 255).round(), l = math.sqrt(dx * dx + dy * dy + 1);
        col
          ..[i] = c
          ..[i + 1] = (c - 3).clamp(0, 255)
          ..[i + 2] = (c - 4).clamp(0, 255)
          ..[i + 3] = 255;
        nor
          ..[i] = ((-dx / l * .5 + .5) * 255).round()
          ..[i + 1] = ((-dy / l * .5 + .5) * 255).round()
          ..[i + 2] = ((1 / l * .5 + .5) * 255).round()
          ..[i + 3] = 255;
      }
    }
    _fibres = Texture2D.fromPixels(col, n, n);
    _bumps = Texture2D.fromPixels(nor, n, n, content: TextureContent.normal);
  }

  /// Puts a bone's lower end at [at], pointing [up], with its front towards [front].
  void bone(String name, Vector3 at, Vector3 up, Vector3 front) => _bones[name]!
    ..position = at
    ..rotation = axes(up, front);

  /// The middle of a muscle right now.
  Vector3 where(String muscle) {
    Vector3 p(String b) => _bones[b]!.position;
    return switch (muscle) {
      'chest' || 'upperback' || 'front' || 'side' || 'rear' => p('chest') + (p('pelvis') - p('chest')) * .12,
      'lats' || 'abs' || 'obliques' || 'lowerback' => (p('chest') + p('pelvis')) * .5,
      'glutes' || 'hipflexors' => p('pelvis'),
      'biceps' || 'triceps' => (p('uarm_r') + p('chest')) * .5,
      'forearms' => (p('farm_r') + p('uarm_r')) * .5,
      'calves' || 'shins' => (p('thigh_r') + p('shin_r')) * .5,
      _ => (p('thigh_r') + p('pelvis')) * .5,
    };
  }

  /// Whether the trunk is more up than along the floor.
  bool get upright => (_bones['chest']!.position - _bones['pelvis']!.position).normalized().y > .75;

  /// Colours a muscle by [level], from 0 (resting) to 3 (main work). [heat] from 0 to 1 is the effort right now.
  void tone(String muscle, double level, {double heat = 1}) {
    final l = level.clamp(0.0, 3.0), i = math.min(2, l.floor());
    final c = Color.lerp(muscleTones[i], muscleTones[i + 1], l - i)!;
    for (final p in muscles[muscle]!.parts) {
      _skin[p]!
        ..setBaseColor(Color.lerp(muscleTones[0], c, .75 + .25 * heat)!.toRgba())
        ..setEmissiveColor(c.toRgba())
        ..emissiveStrength = l < 1 ? 0 : (l / 3) * (.08 + .2 * heat);
    }
  }

  /// Turns a hand: [up] points back to the elbow, [palm] is where the palm looks, [fist] closes the fingers from 0 to 1.
  void hand(String side, Vector3 wrist, Vector3 up, Vector3 palm, double fist) {
    final y = up.normalized(), x = (palm - y * palm.dot(y)).normalized();
    bone('hand$side', wrist, y, x);
    final a = fist * 1.35, b = a + fist * 1.55;
    final p = wrist - y * .0899;
    Vector3 up_(double t) => y * math.cos(t) - x * math.sin(t);
    Vector3 pa_(double t) => x * math.cos(t) + y * math.sin(t);
    bone('fingers$side', p, up_(a), pa_(a));
    bone('tips$side', p - up_(a) * .0418, up_(b), pa_(b));
  }
}
