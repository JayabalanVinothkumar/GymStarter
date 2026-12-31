/// Shows a 3D scene in the page: waits for the engine, turns with a sideways drag, and has a plain fallback.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'kit.dart';
import 'surface.dart';

/// Where the camera looks and from where. [yaw] 0 looks along the lateral axis, positive goes to the front.
class Shot {
  const Shot(this.x, this.y, this.z, {required this.dist, this.yaw = 0, this.lift = .16});
  final double x, y, z, dist, yaw, lift;

  Shot mix(Shot b, double t) => Shot(
    lerp(x, b.x, t), lerp(y, b.y, t), lerp(z, b.z, t), //
    dist: lerp(dist, b.dist, t), yaw: lerp(yaw, b.yaw, t), lift: lerp(lift, b.lift, t),
  );
  Shot turned(double by) => Shot(x, y, z, dist: dist, yaw: yaw + by, lift: lift);

  PerspectiveCamera camera(double aspect) {
    // Shots are framed for a view as wide as it is high. Narrow views step back.
    final d = dist * (aspect < 1 ? 1 / aspect : 1), c = math.cos(lift);
    return PerspectiveCamera(
      fovRadiansY: .55,
      position: v3(x + math.sin(yaw) * c * d, y + math.sin(lift) * d, z + math.cos(yaw) * c * d),
      target: v3(x, y, z),
    );
  }
}

/// A scene with its own clock. The page keeps one and calls into it.
abstract class Show {
  final Scene scene = studio();
  final Mats mats = Mats();

  /// True when the phone asks for less movement.
  bool still = false;

  /// Whether the page is dark, and how wide the view is for its height. Set before every frame.
  bool dark = false;
  double aspect = 1, height = 400;

  /// Reads the models this scene needs.
  Future<void> load() async {}
  bool get loaded => true;

  /// Builds the nodes, after the engine and the models are ready.
  void build();

  /// Moves things on. [time] is seconds since the start, [dt] since the last frame.
  void tick(double time, double dt);

  /// The camera for this frame.
  Shot get shot;

  void drag(double dx, double dy) {}
  void release(double vx) {}
}

class ShowView extends StatefulWidget {
  const ShowView(this.create, {super.key, required this.label, this.vertical = false, this.onReady, this.onTap});

  /// Makes the show once the engine is up.
  final Show Function() create;
  final String label;

  /// Also takes up and down drags. Otherwise those scroll the page.
  final bool vertical;
  final void Function(Show s)? onReady;

  /// A tap, from 0 to 1 across and down.
  final void Function(double x, double y)? onTap;

  @override
  State<ShowView> createState() => _ShowViewState();
}

class _ShowViewState extends State<ShowView> {
  static bool _engine = false;
  Show? _show;
  double _time = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    try {
      if (!_engine) await Scene.initializeStaticResources();
      _engine = true;
      if (!Looks.ready) await Looks.load();
      final show = widget.create();
      if (!show.loaded) await show.load();
      if (mounted) setState(() => _start(show));
    } catch (_) {
      if (mounted) setState(() => _failed = true); // no 3D on this device, the rest of the app still works
    }
  }

  void _start(Show show) {
    try {
      _show = show;
      show
        ..dark = Theme.of(context).brightness == Brightness.dark
        ..build();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onReady?.call(_show!);
      });
    } catch (_) {
      _failed = true; // no 3D on this device, the rest of the app still works
    }
  }

  @override
  void dispose() {
    _show?.scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _show;
    Widget child;
    if (_failed) {
      child = const Center(child: Text('3D is not available in this browser.'));
    } else if (s == null) {
      child = const SizedBox.expand();
    } else {
      s.still = MediaQuery.disableAnimationsOf(context);
      child = LayoutBuilder(
        builder: (context, box) => TweenAnimationBuilder(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 350),
          builder: (_, v, view) => Opacity(opacity: v, child: view),
          child: SceneView(
            s.scene,
            pixelRatio: math.min(MediaQuery.devicePixelRatioOf(context), 2),
            cameraBuilder: (_) => s.shot.camera(s.aspect),
            onTick: (_, dt) {
              final d = math.min(dt, .1);
              _time += d;
              s
                ..aspect = box.maxWidth / box.maxHeight
                ..height = box.maxHeight;
              s.tick(_time, d);
            },
          ),
        ),
      );
    }
    return Semantics(
      image: true,
      label: widget.label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: widget.onTap == null ? null : (d) => widget.onTap!(d.localPosition.dx / context.size!.width, d.localPosition.dy / context.size!.height),
          onHorizontalDragUpdate: widget.vertical ? null : (d) => s?.drag(d.delta.dx, 0),
          onHorizontalDragEnd: widget.vertical ? null : (d) => s?.release(d.velocity.pixelsPerSecond.dx),
          onPanUpdate: widget.vertical ? (d) => s?.drag(d.delta.dx, d.delta.dy) : null,
          onPanEnd: widget.vertical ? (d) => s?.release(d.velocity.pixelsPerSecond.dx) : null,
          child: child,
        ),
      ),
    );
  }
}

/// Turning with a finger: follows it, keeps some speed, then slows down.
class Turn {
  double angle = 0, speed = 0;
  bool held = false;
  void drag(double dx) {
    held = true;
    angle -= dx * .011;
    speed = 0;
  }

  void release(double vx) {
    held = false;
    speed = (-vx * .011).clamp(-14.0, 14.0);
  }

  /// With [home], it swings back to where it started.
  void tick(double dt, {bool home = false}) {
    if (held) return;
    angle += speed * dt;
    speed = damp(speed, 0, 2.2, dt);
    if (home && speed.abs() < 1.2) {
      final rest = (angle / (2 * math.pi)).round() * 2 * math.pi;
      angle = damp(angle, rest, 2.4, dt);
    }
  }
}
