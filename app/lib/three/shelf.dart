/// A shelf of books. Drag along it, and the book in the middle comes out.
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'kit.dart';
import 'view.dart';

class ShelfShow extends Show {
  ShelfShow(this.count, {this.onPick, int at = 0}) : _to = at.toDouble(), _at = at.toDouble();
  final int count;

  /// Told when another book is in the middle.
  void Function(int i)? onPick;
  double _to, _at;
  bool _held = false;
  int _told = 0;
  final _row = Node(), _books = <Node>[], _x = <double>[], _wide = <double>[];

  set pick(int i) {
    _to = i.clamp(0, count - 1).toDouble();
    _tell();
  }

  void _tell() {
    final i = _to.round().clamp(0, count - 1);
    if (i == _told) return;
    _told = i;
    onPick?.call(i);
  }

  @override
  void build() {
    const covers = [Color(0xFF26292C), accentInk, Color(0xFFF1F3F4), Color(0xFF8E979C), Color(0xFFD8462A)];
    _told = _to.round();
    var x = 0.0;
    for (var i = 0; i < count; i++) {
      // Every book its own size, the same each time.
      final wide = .085 + (i * 37 % 5) * .012, high = .5 + (i * 53 % 7) * .025, deep = .36 + (i * 29 % 4) * .012;
      final cover = covers[(i * 3 + i ~/ 5) % covers.length], n = Node();
      n
        ..add(part(roundBox(wide, high, deep, .008), paint(cover, rough: .7, on: Grain.cloth, size: .5, deep: .5), v3(0, high / 2, 0)))
        ..add(part(roundBox(wide - .018, high - .024, .02, .003), paint(const Color(0xFFF6F2E8), rough: .95), v3(0, high / 2, -deep / 2 - .002)));
      // Two bands and a label on the spine.
      final band = paint(i.isEven ? const Color(0xFFFFFFFF) : const Color(0xFF26292C), rough: .7);
      for (final y in [.12, .88]) {
        n.add(part(roundBox(wide + .003, .014, .02, .002), band, v3(0, high * y, deep / 2 - .008)));
      }
      n.add(part(roundBox(wide * .62, high * .34, .012, .003), band, v3(0, high * .55, deep / 2 - .002)));
      x += wide / 2;
      _x.add(x);
      _wide.add(wide);
      x += wide / 2 + .006;
      _books.add(n);
      _row.add(n);
    }
    // The shelf itself moves along with the books, longer than the view.
    final wood = paint(dark ? const Color(0xFF2B3034) : const Color(0xFFE6EAEC), rough: .9, on: Grain.coat);
    _row
      ..add(part(roundBox(x + 4, .05, .5, .012), wood, v3(x / 2, -.026, -.02)))
      ..add(part(roundBox(x + 4, .9, .03, .008), wood, v3(x / 2, .42, -.29)));
    scene.add(_row);
    tick(0, 0);
  }

  double _place(double i) {
    final a = i.floor().clamp(0, count - 1), b = math.min(a + 1, count - 1);
    return lerp(_x[a], _x[b], i - a);
  }

  @override
  void drag(double dx, double dy) {
    _held = true;
    _to = (_to - dx * .028).clamp(-.4, count - .6);
    _tell();
  }

  @override
  void release(double vx) {
    _held = false;
    _to = (_to - (vx * .0022).clamp(-3.0, 3.0)).roundToDouble().clamp(0, count - 1);
    _tell();
  }

  @override
  void tick(double time, double dt) {
    _at = still ? _to : damp(_at, _to, _held ? 22 : 9, dt);
    _row.position = v3(-_place(_at.clamp(0, count - 1)), 0, 0);
    for (final (i, n) in _books.indexed) {
      final off = i - _at, near = smooth(math.max(0, 1 - off.abs()));
      // The chosen one comes out and turns a little, its neighbours make room.
      final room = off.abs() < .01 ? 0.0 : off.sign * smooth(math.min(1, off.abs())) * .07;
      n
        ..position = v3(_x[i] + room, near * .03, near * .27)
        ..rotation = Quaternion.axisAngle(v3(0, 1, 0), near * -.5) * Quaternion.axisAngle(v3(1, 0, 0), near * .06);
    }
  }

  @override
  Shot get shot => const Shot(0, .3, 0, dist: 1.95, yaw: 0, lift: .16);
}

const accentInk = Color(0xFFFF4A1C);
