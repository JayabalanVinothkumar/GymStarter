/// The people in the 3D scenes: a sculpted man and woman, and the anatomy shown when you look at one muscle.
///
/// The bodies are shaped from the MakeHuman base mesh (CC0). The muscles and bones come from BodyParts3D,
/// (c) The Database Center for Life Science, CC BY 4.0. See tool/anatomy.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui show Color, ImageByteFormat, instantiateImageCodec;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector4;

import '../muscles.dart';
import 'kit.dart';

enum Who { man, woman }

/// The colours of a muscle by how hard it works: resting, steadying, helping, main.
const muscleTones = [ui.Color(0xFFDFE0E1), ui.Color(0xFFF2CDC6), ui.Color(0xFFEA9F95), ui.Color(0xFFDB5B55)];

/// The colours of the muscle look: resting muscles in red, working ones in gold.
const restTone = ui.Color(0xFFA8433C), goldTones = [restTone, ui.Color(0xFFBE6A3C), ui.Color(0xFFDD9A35), ui.Color(0xFFFFC52E)];
const _clay = ui.Color(0xFFEFE6DD), _boneTone = ui.Color(0xFFEDE8DF);

/// Lengths of a figure in metres, from joint to joint. [sole] is the height of the ankle above the ground.
class Size {
  const Size({
    required this.thigh, required this.shin, required this.upperArm, required this.foreArm, required this.trunk, required this.hip, required this.shoulder, //
    required this.neckUp, required this.neckFront, required this.headUp, required this.headFront, required this.palm, required this.finger, required this.sole,
  });
  final double thigh, shin, upperArm, foreArm, trunk, hip, shoulder, neckUp, neckFront, headUp, headFront, palm, finger, sole;
}

const _sizes = {
  Who.man: Size(
    thigh: .4101, shin: .4334, upperArm: .2485, foreArm: .2608, trunk: .4401, hip: .1058, shoulder: .2061, //
    neckUp: .1004, neckFront: -.0061, headUp: .0926, headFront: .02, palm: .1097, finger: .036, sole: .0853,
  ),
  Who.woman: Size(
    thigh: .397, shin: .4423, upperArm: .2549, foreArm: .2346, trunk: .4719, hip: .0993, shoulder: .17, //
    neckUp: .0947, neckFront: -.0241, headUp: .1038, headFront: .02, palm: .0962, finger: .0322, sole: .0896,
  ),
};

/// A model with bones that a [Trainer] can pose.
abstract class Figure {
  Figure(this.root, this.size) {
    void look(Node n) {
      _bones[n.name] = n;
      n.frustumCulled = false; // its limits are those of the standing pose
      n.children.forEach(look);
    }

    look(root);
  }

  final Node root;
  final Size size;
  final _bones = <String, Node>{};

  /// Puts a bone's lower end at [at], pointing [up], with its front towards [front].
  void bone(String name, Vector3 at, Vector3 up, Vector3 front) => _bones[name]
    ?..position = at
    ..rotation = axes(up, front);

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

  /// Turns a hand: [up] points back to the elbow, [palm] is where the palm looks, [fist] closes the fingers from 0 to 1.
  void hand(String side, Vector3 wrist, Vector3 up, Vector3 palm, double fist) {
    final y = up.normalized(), x = (palm - y * palm.dot(y)).normalized();
    bone('hand$side', wrist, y, x);
    final a = fist * 1.35, b = a + fist * 1.55;
    final p = wrist - y * size.palm;
    Vector3 up_(double t) => y * math.cos(t) - x * math.sin(t);
    Vector3 pa_(double t) => x * math.cos(t) + y * math.sin(t);
    bone('fingers$side', p, up_(a), pa_(a));
    bone('tips$side', p - up_(a) * size.finger, up_(b), pa_(b));
  }

  /// Colours the muscles by level, from 0 (resting) to 3 (main work). [tension] from 0 to 1 is how far they have contracted.
  void tone(Map<String, double> levels, double tension);
}

/// Reads a file once. A failed try can be repeated.
class _Once<T> {
  _Once(this._read);
  final Future<T> Function() _read;
  T? value;
  Future<void>? _going;
  Future<void> call() => _going ??= () async {
    try {
      value = await _read();
    } catch (_) {
      _going = null;
      rethrow;
    }
  }();
}

/// The sculpted man or woman.
class Body extends Figure {
  /// [far] is a lighter copy for figures in the distance. [ghost] draws the whole body in that one colour.
  Body(Who who, {bool far = false, ui.Color? ghost}) : super((far ? _far : _near)[who]!.value!.clone(), _sizes[who]!) {
    final skin = _bones['m_body']!;
    final Material m;
    if (ghost != null) {
      m = flat(ghost)..vertexColorWeight = 0;
      skin.shadowCastingMode = ShadowCastingMode.off;
    } else {
      _skin = paint(_clay, rough: .82);
      m = _skin!;
    }
    _tinted = !far && ghost == null;
    skin.mesh = Mesh.primitives(primitives: [for (final p in skin.mesh!.primitives) MeshPrimitive(p.geometry, m)]);
  }

  static final _near = {for (final w in Who.values) w: _Once(() => Node.fromGlbAsset('assets/body/${w.name}.glb'))};
  static final _far = {for (final w in Who.values) w: _Once(() => Node.fromGlbAsset('assets/body/${w.name}_far.glb'))};
  static final _map = _Once(_readMap);

  static bool ready(Who who) => _near[who]!.value != null && _map.value != null && _far.values.every((f) => f.value != null);

  /// Reads the models once. Every figure is a copy that shares its shapes.
  static Future<void> load(Who who) => Future.wait([_near[who]!(), for (final f in _far.values) f(), _map()]);

  PhysicallyBasedMaterial? _skin;
  late final bool _tinted;
  String? _shown;

  /// The order of the muscles in assets/body/muscles.png.
  static const _order = [
    'chest', 'front', 'side', 'rear', 'biceps', 'triceps', 'forearms', 'upperback', 'lats', 'lowerback', //
    'abs', 'obliques', 'hipflexors', 'glutes', 'quads', 'hams', 'adductors', 'calves', 'shins',
  ];

  /// Which muscle lies under each point of the skin (red) and how surely (green). Both bodies share it.
  static Future<(Uint8List, int)> _readMap() async {
    final raw = await rootBundle.load('assets/body/muscles.png');
    final image = (await (await ui.instantiateImageCodec(raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes))).getNextFrame()).image;
    final px = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final size = image.width;
    image.dispose();
    return (px.buffer.asUint8List(px.offsetInBytes, px.lengthInBytes), size);
  }

  static final _tints = <String, (Texture2D, Texture2D)>{};

  /// The skin colour and the glow for these levels, drawn once.
  static (Texture2D, Texture2D) _tint(String key, Map<String, double> levels) => _tints[key] ??= () {
    if (_tints.length > 5) _tints.remove(_tints.keys.first);
    final (map, n) = _map.value!;
    final to = Int32List(256 * 3), glow = Float32List(256);
    for (var i = 0; i < 256; i++) {
      final l = (i == 0 || i > _order.length ? 0.0 : levels[_order[i - 1]] ?? 0).clamp(0.0, 3.0), k = math.min(2, l.floor());
      final c = l == 0 ? const ui.Color(0xFFFFFFFF) : ui.Color.lerp(k == 0 ? const ui.Color(0xFFFFFFFF) : muscleTones[k], muscleTones[k + 1], l - k)!;
      to
        ..[i * 3] = (c.r * 255).round()
        ..[i * 3 + 1] = (c.g * 255).round()
        ..[i * 3 + 2] = (c.b * 255).round();
      glow[i] = l / 3;
    }
    final a = Uint8List(n * n * 4), e = Uint8List(n * n * 4);
    for (var p = 0; p < a.length; p += 4) {
      final id = map[p] * 3, w = map[p + 1] / 255, g = glow[map[p]] * w;
      a
        ..[p] = (255 + (to[id] - 255) * w).round()
        ..[p + 1] = (255 + (to[id + 1] - 255) * w).round()
        ..[p + 2] = (255 + (to[id + 2] - 255) * w).round()
        ..[p + 3] = 255;
      e
        ..[p] = (214 * g).round()
        ..[p + 1] = (52 * g).round()
        ..[p + 2] = (44 * g).round()
        ..[p + 3] = 255;
    }
    return (Texture2D.fromPixels(a, n, n), Texture2D.fromPixels(e, n, n));
  }();

  @override
  void tone(Map<String, double> levels, double tension) {
    final m = _skin;
    if (m == null || !_tinted) return;
    final key = [for (final o in _order) (levels[o] ?? 0).toStringAsFixed(2)].join(' ');
    if (key != _shown) {
      _shown = key;
      final (skin, glow) = _tint(key, levels);
      m
        ..baseColorTexture = skin
        ..emissiveTexture = glow;
    }
    final g = .05 + .2 * tension; // a muscle that contracts lights up
    m.emissiveFactor = Vector4(g, g, g, 1);
  }
}

/// Real muscles on the skeleton, for a look at one muscle alone.
class Anatomy extends Figure {
  Anatomy()
    : super(
        _model.value!.clone(),
        const Size(
          thigh: .4654, shin: .4013, upperArm: .2876, foreArm: .2555, trunk: .5232, hip: .1, shoulder: .1733, //
          neckUp: .0627, neckFront: -.0157, headUp: .094, headFront: .026, palm: .0899, finger: .0418, sole: .0621,
        ),
      ) {
    for (final e in _bones.entries) {
      final n = e.value;
      if (n.mesh == null || !e.key.startsWith('m_')) continue;
      final part = e.key.substring(2), m = _paint[part] = paint(const {'skel', 'head', 'hand'}.contains(part) ? _boneTone : muscleTones[0], rough: .8)..doubleSided = true;
      n.mesh = Mesh.primitives(primitives: [for (final p in n.mesh!.primitives) MeshPrimitive(p.geometry, m)]);
    }
  }

  static final _model = _Once(() => Node.fromGlbAsset('assets/body/anatomy.glb'));
  static bool get ready => _model.value != null;
  static Future<void> load() => _model();

  final _paint = <String, PhysicallyBasedMaterial>{};

  /// Shows every muscle in red, with the working ones in gold, instead of the working ones alone on the bones.
  bool whole = false;

  void _all(Map<String, double> levels, double tension) {
    final of = {
      for (final e in levels.entries)
        for (final p in muscles[e.key]!.parts) p: e.value,
    };
    for (final MapEntry(key: part, value: m) in _paint.entries) {
      final n = _bones['m_$part']!;
      n.visible = true;
      if (const {'skel', 'head', 'hand'}.contains(part)) continue;
      final l = (of[part] ?? 0).clamp(0.0, 3.0), k = math.min(2, l.floor());
      final c = ui.Color.lerp(goldTones[k], goldTones[k + 1], l - k)!;
      m.setBaseColor(ui.Color.lerp(restTone, c, l == 0 ? 0 : .7 + .3 * tension)!.toRgba());
      if (n.morphTargetCount > 0) n.setMorphWeight(0, l == 0 ? 0 : tension);
    }
  }

  /// Shows the muscles in [levels] and the bones. A contracted muscle is shorter, so it gets thicker.
  @override
  void tone(Map<String, double> levels, double tension) {
    if (whole) return _all(levels, tension);
    final on = {
      for (final e in levels.entries)
        if (e.value > 0) ...muscles[e.key]!.parts,
    };
    for (final MapEntry(key: part, value: m) in _paint.entries) {
      final n = _bones['m_$part']!, bony = const {'skel', 'head', 'hand'}.contains(part);
      n.visible = bony || on.contains(part);
      if (bony || !n.visible) continue;
      m.setBaseColor(ui.Color.lerp(muscleTones[2], muscleTones[3], .4 + .6 * tension)!.toRgba());
      if (n.morphTargetCount > 0) n.setMorphWeight(0, tension);
    }
  }
}
