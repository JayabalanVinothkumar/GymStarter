// Shows one 3D scene for checks and pictures: flutter run -d chrome -t tool/preview.dart, then ?ex=row&spot=weight&w=20
import 'package:material_ui/material_ui.dart';

import 'package:first_rep/bridge.dart';
import 'package:first_rep/three/bag.dart';
import 'package:first_rep/three/barbell.dart';
import 'package:first_rep/three/figure.dart';
import 'package:first_rep/three/gym.dart';
import 'package:first_rep/three/shelf.dart';
import 'package:first_rep/three/stage.dart';
import 'package:first_rep/three/view.dart';

void main() {
  runApp(const MaterialApp(home: Dev()));
  Bridge.started();
}

class Dev extends StatelessWidget {
  const Dev({super.key});
  @override
  Widget build(BuildContext context) {
    final q = Uri.base.queryParameters, ids = (q['ex'] ?? 'row').split(',');
    if (q['one'] != null) return _OneByOne(ids, (id) => _view(context, {...q, 'ex': id}));
    if (ids.length > 1) {
      return GridView.count(crossAxisCount: int.parse(q['cols'] ?? '3'), children: [for (final id in ids) _view(context, {...q, 'ex': id.split(':').first, if (id.contains(':')) 't': id.split(':').last})]);
    }
    return _view(context, q);
  }

  Widget _view(BuildContext context, Map<String, String> q) {
    return ColoredBox(
      color: q['bg'] != null ? Color(int.parse(q['bg']!, radix: 16)) : q['dark'] == null ? const Color(0xFFE9ECED) : const Color(0xFF17191B),
      child: ShowView(() => switch (q['show']) {
        'bar' => BarbellShow(int.parse(q['done'] ?? '2'), 3),
        'bag' => BagShow(const ['shoes', 'clothes', 'towelbig', 'lock', 'bottle', 'bag', 'shower'], (q['have'] ?? '').split(',').toSet()),
        'gym' => GymShow(int.parse(q['step'] ?? '0')),
        'shelf' => ShelfShow(15, at: int.parse(q['step'] ?? '0')),
        _ => StageShow(q['ex'] ?? 'row', who: Who.values.byName(q['who'] ?? 'man'), step: double.parse(q['s'] ?? '5'), weight: double.parse(q['w'] ?? '20'))
          ..scrub = q['t'] == null ? null : double.parse(q['t']!)
          ..speed = double.parse(q['speed'] ?? '1')
          ..near = q['near']
          ..close = q['bg'] != null || q['close'] != null
          ..muscleLook = q['look'] == '1'
          ..focus = q['m']
          ..back = q['back'] != null
          ..face = q['face'] == null ? null : Face.values.byName(q['face']!)
          ..spot = Spot.values.byName(q['spot'] ?? 'move')
          ..restLeft = (() => double.parse(q['left'] ?? '0')),
      }, label: 'test'),
    );
  }
}

/// Shows one exercise after the other. A click brings the next, which is quicker than loading a page for each.
class _OneByOne extends StatefulWidget {
  const _OneByOne(this.ids, this.view);
  final List<String> ids;
  final Widget Function(String id) view;
  @override
  State<_OneByOne> createState() => _OneByOneState();
}

class _OneByOneState extends State<_OneByOne> {
  int _i = 0;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _i = (_i + 1) % widget.ids.length),
    child: KeyedSubtree(key: ValueKey(_i), child: widget.view(widget.ids[_i])),
  );
}
