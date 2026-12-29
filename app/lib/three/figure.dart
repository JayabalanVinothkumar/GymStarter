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
const muscleTones = [Color(0xFFDFE0E1), Color(0xFFF2CDC6), Color(0xFFEA9F95), Color(0xFFDB5B55)];
const _bone = Color(0xFFEDEBE4), _skinTone = Color(0xFFE6E5E4), ink = Color(0xFF26282B);

class Figure {
  /// [far] is a lighter copy for figures in the distance. [ghost] draws the whole body in that one colour.
  Figure({bool far = false, Color? ghost}) : root = (far ? _far : _model)!.clone() {
    final line = flat(ghost == null ? ink : Color.lerp(ghost, const Color(0xFF7C8286), .35)!)..vertexColorWeight = 0;
    void look(Node n) {
      _bones[n.name] = n;
      n.frustumCulled = false; // its limits are those of the standing pose
      final drawn = n.name.startsWith('i_');
      if (n.mesh != null && (drawn || n.name.startsWith('m_'))) {
        final part = n.name.substring(2);
        final UnlitMaterial m;
        if (drawn) {
          m = line;
          n.shadowCastingMode = ShadowCastingMode.off;
          n.setMorphWeight(0, far ? 3.4 : 2.6);
          _lines.add((n, part == 'skel' ? .7 : 1));
        } else if (ghost != null) {
          m = flat(ghost)..vertexColorWeight = 0;
          n.shadowCastingMode = ShadowCastingMode.off;
        } else {
          m = flat(switch (part) {
            'head' || 'hand' => _skinTone,
            'core' => const Color(0xFFB4B5B7),
            'bone' || 'skel' => _bone,
            _ => muscleTones[0],
          });
          m.vertexColorWeight = .6;
          if (!far && !_plain.contains(part)) m.baseColorTexture = _faint;
        }
        if (!drawn && part != 'core') m.doubleSided = true;
        n.mesh = Mesh.primitives(primitives: [for (final p in n.mesh!.primitives) MeshPrimitive(p.geometry, m)]);
        (_parts[part] ??= []).add(n);
        if (!drawn) _skin[part] = m;
      }
      n.children.forEach(look);
    }

    look(root);
    alone(null);
  }

  static const _plain = {'head', 'hand', 'core', 'bone', 'skel'};

  static Node? _model, _far;
  static Texture2D? _faint, _strong;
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
  final _lines = <(Node, double)>[];
  final _skin = <String, UnlitMaterial>{};
  final _parts = <String, List<Node>>{};

  /// Muscle fibres: thin ink strokes along the muscle, drawn once in code. Faint ones for a resting muscle.
  static void _makeFibres() {
    const n = 256;
    final r = math.Random(11), h = Float64List(n * n);
    for (var k = 0; k < 46; k++) {
      final x0 = r.nextDouble() * n, y0 = r.nextInt(n), len = 90 + r.nextInt(150), w = .7 + r.nextDouble() * 1.1, wob = r.nextDouble() * 4, ph = r.nextDouble() * 6.28;
      for (var j = 0; j < len; j++) {
        final y = (y0 + j) % n, x = x0 + math.sin(y / n * 2 * math.pi + ph) * wob;
        final fade = math.sin(j / len * math.pi), wide = w * (.5 + .5 * fade); // thin at both ends, like a pen stroke
        for (var i = (x - 3 * wide).floor(); i <= x + 3 * wide; i++) {
          final d = (i - x) / wide, at = y * n + i % n;
          h[at] = math.max(h[at], fade * math.exp(-d * d));
        }
      }
    }
    Texture2D draw(double dark) {
      final p = Uint8List(n * n * 4);
      for (var i = 0; i < n * n; i++) {
        final c = (255 * (1 - dark * h[i])).round();
        p
          ..[i * 4] = c
          ..[i * 4 + 1] = c
          ..[i * 4 + 2] = c
          ..[i * 4 + 3] = 255;
      }
      return Texture2D.fromPixels(p, n, n);
    }

    _faint = draw(.28);
    _strong = draw(.72);
  }

  /// Puts a bone's lower end at [at], pointing [up], with its front towards [front].
  void bone(String name, Vector3 at, Vector3 up, Vector3 front) => _bones[name]!
    ..position = at
    ..rotation = axes(up, front);

  /// How thick the ink lines are, in millimetres.
  set line(double mm) {
    for (final (n, k) in _lines) {
      n.setMorphWeight(0, mm * k);
    }
  }

  /// Where a bone is right now.
  Vector3 at(String bone) => _bones[bone]!.position;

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

  /// Colours a muscle by [level], from 0 (resting) to 3 (main work). [tension] from 0 to 1 is how far it has contracted:
  /// a contracted muscle is shorter, so it gets thicker.
  void tone(String muscle, double level, {double tension = 1}) {
    final l = level.clamp(0.0, 3.0), i = math.min(2, l.floor());
    final c = Color.lerp(muscleTones[i], muscleTones[i + 1], l - i)!;
    for (final p in muscles[muscle]!.parts) {
      _skin[p]!
        ..setBaseColor(Color.lerp(muscleTones[0], c, .8 + .2 * tension)!.toRgba())
        ..baseColorTexture = _faint == null || _skin[p]!.baseColorTexture == null ? null : (l >= 1.5 ? _strong : _faint);
      for (final n in _parts[p]!) {
        if (n.morphTargetCount > 1) n.setMorphWeight(1, l < 1 ? 0 : tension * l / 3);
      }
    }
  }

  /// Shows one muscle on the skeleton, or the whole body again.
  void alone(String? muscle) {
    final keep = muscle == null ? null : {...muscles[muscle]!.parts, 'skel', 'head', 'hand'};
    for (final e in _parts.entries) {
      for (final n in e.value) {
        n.visible = keep?.contains(e.key) ?? e.key != 'skel';
      }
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
