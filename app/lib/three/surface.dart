/// What things are made of: flesh, skin, cloth and steel, and the studio whose light they reflect.
///
/// The shaders are in assets/materials, the pictures in assets/surface. See tool/surfaces.
library;

import 'package:flutter_scene/scene.dart';

const _fleshSource = FmatSource<FmatFeature>('assets/materials/flesh.fmat');
const _personSource = FmatSource<FmatFeature>('assets/materials/person.fmat');
final _person = FmatMaterial.define(_personSource);
final _flesh = FmatMaterial.define(_fleshSource);

/// The surfaces of things.
enum Grain { steel, rubber, leather, coat, cloth }

abstract final class Looks {
  /// Slope and roughness of each surface.
  static final grain = <Grain, (Texture2D, Texture2D)>{};
  static Texture2D? floor;

  static Texture2D? _fibres, _eye;
  static EnvironmentMap? studio;
  static Future<void>? _going;

  static bool get ready => studio != null;

  /// Reads the pictures once. A failed try can be repeated.
  static Future<void> load() => _going ??= () async {
    try {
      final (fibres, eye, light) = await (
        Texture2D.fromAsset('assets/surface/fibres.png', content: TextureContent.data),
        Texture2D.fromAsset('assets/surface/eye.jpg'),
        EnvironmentMap.fromEquirectImageAsset(assetPath: 'assets/surface/studio.hdr', maxWidth: 512),
      ).wait;
      Future<Texture2D> data(String n) => Texture2D.fromAsset('assets/surface/$n.png', content: TextureContent.data);
      await Future.wait([
        for (final g in Grain.values) (data('${g.name}_n'), data('${g.name}_r')).wait.then((t) => grain[g] = t),
        Texture2D.fromAsset('assets/surface/floor.png').then((t) => floor = t),
      ]);
      _fibres = fibres;
      _eye = eye;
      studio = light;
    } catch (_) {
      _going = null;
      rethrow;
    }
  }();

  /// Muscle and tendon, or [bone].
  static FmatMaterial flesh({bool bone = false}) => FmatMaterial(_flesh)
    ..parameters.setTextureSource('fibres', _fibres!)
    ..parameters.setFloat('bone', bone ? 1 : 0);

  /// Skin, clothes, shoes, hair and eyes of the dressed man and woman.
  static FmatMaterial person() => FmatMaterial(_person)
    ..parameters.setTextureSource('weave', grain[Grain.cloth]!.$1)
    ..parameters.setTextureSource('pores', grain[Grain.leather]!.$1)
    ..parameters.setTextureSource('strands', _fibres!);

  /// Eyes, wet and shiny.
  static PhysicallyBasedMaterial eye() => PhysicallyBasedMaterial()
    ..baseColorTexture = _eye
    ..metallicFactor = 0
    ..roughnessFactor = .06
    ..vertexColorWeight = 0;
}
