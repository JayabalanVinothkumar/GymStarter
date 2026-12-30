part of 'trainer.dart';

/// The second set of exercises: at home, with dumbbells, and the rest of the gym floor.
/// Drawn like the first set. The shoulder is 31 to 34 units from the hip, whatever the drawing says, so fixed hands are
/// placed for that length.
const _standing = _Pose((117, 44), (116, 88), (116, 146), (119, 86));
const _hinged = _Pose((140, 74), (99, 91), (114, 146), (140, 112));

const _more = <String, _Move>{
  // ---------- nothing needed ----------
  'squat': _Move(
    _Pose((118, 44), (117, 88), (118, 146), (128, 82)), _Pose((130, 73), (97, 112), (118, 146), (163, 72)),
    handZ: (.2, .14), footZ: .17, look: .86, //
  ),
  'splitsquat': _Move(
    _Pose((112, 46), (111, 91), (135, 146), (113, 88)), _Pose((114, 71), (111, 115), (135, 146), (115, 113)),
    foot2: ((82, 138), (82, 138)), tip: [0, 0, -52, -58], handZ: (.24, .24), look: .8, //
  ),
  'lunge': _Move(
    _Pose((117, 44), (116, 88), (120, 146), (119, 86)), _Pose((113, 70), (109, 114), (128, 146), (114, 112)),
    foot2: ((116, 146), (80, 138)), tip: [0, 0, 0, -58], handZ: (.24, .24), look: .84, //
  ),
  'wallsit': _Move(
    _Pose((98, 71), (98, 115), (126, 146), (124, 108)), _Pose((98, 71.6), (98, 115.6), (126, 146), (124, 108.6)),
    handZ: (.16, .16), view: .8, look: .74, //
  ),
  'kneepushup': _Move(
    _Pose((151, 103), (114, 127), (62, 134), (142, 144)), _Pose((163, 133), (119, 138), (62, 134), (142, 144)),
    tip: [200, 200, 200, 200], handZ: (.27, .27), flare: 45, look: .4, zoom: .95, //
  ),
  'floorpushup': _Move(
    _Pose((158, 106), (116, 119), (60, 137), (148, 144)), _Pose((163, 134), (119, 137), (60, 137), (148, 144)),
    knee: 1, tip: [-68, -68, -68, -68], handZ: (.27, .27), flare: 45, look: .4, //
  ),
  'pike': _Move(
    _Pose((136, 128), (108, 95), (70, 139), (152, 144)), _Pose((150, 139), (117, 110), (70, 139), (152, 144)),
    knee: 1, tip: [-58, -58, -58, -58], handZ: (.24, .24), flare: 35, look: .5, //
  ),
  'birddog': _Move(
    _Pose((144, 113), (100, 114), (72, 141), (133, 144)), _Pose((144, 113), (100, 114), (72, 141), (133, 144)),
    foot2: ((72, 141), (43, 111)), hand2: ((133, 144), (167, 106)), tip: [190, 190, 190, 262], handZ: (.17, .17), look: .45, //
  ),
  'superman': _Move(
    _Pose((156, 138), (112, 138), (53, 139), (190, 137)), _Pose((154, 126), (112, 138.5), (55, 125), (187, 112)),
    knee: 1, tip: [190, 190, 200, 200], handZ: (.2, .24), look: .3, //
  ),
  'pronepull': _Move(
    _Pose((155, 131), (112, 138), (53, 139), (189, 122)), _Pose((154, 128), (112, 138), (53, 139), (147, 120)),
    knee: 1, tip: [190, 190, 190, 190], handZ: (.24, .4), flare: 85, view: .8, look: .3, //
  ),
  'crunch': _Move(
    _Pose((66, 134), (110, 135), (142, 140), (88, 120), (48, 132)), _Pose((74, 111), (110, 135), (142, 140), (100, 104), (48, 132)),
    handZ: (.09, .09), footZ: .13, zoom: .92, look: .35, //
  ),
  'reversecrunch': _Move(
    _Pose((66, 134), (110, 135), (142, 109), (106, 138), (48, 132)), _Pose((66, 134), (108, 125), (112, 88), (106, 138), (48, 132)),
    tip: [60, 80, 60, 80], handZ: (.27, .27), footZ: .08, zoom: .95, look: .45, //
  ),
  'legraise': _Move(
    _Pose((66, 134), (110, 135), (168, 137), (106, 138), (48, 132)), _Pose((66, 134), (110, 135), (116, 77), (106, 138), (48, 132)),
    tip: [55, 130, 55, 130], handZ: (.27, .27), footZ: .06, look: .5, //
  ),
  'climber': _Move(
    _Pose((158, 104), (116, 115), (60, 137), (148, 144)), _Pose((158, 104), (116, 115), (110, 138), (148, 144)),
    foot2: ((110, 138), (60, 137)), tip: [-68, -55, -55, -68], handZ: (.22, .22), look: .45, //
  ),
  'onelegbridge': _Move(
    _Pose((66, 132), (110, 134), (146, 140), (104, 138), (48, 132)), _Pose((66, 132), (106, 112), (146, 140), (104, 138), (48, 132)),
    foot2: ((158, 102), (158, 84)), tip: [0, 0, 60, 60], handZ: (.27, .27), zoom: .95, look: .42, //
  ),
  'dip': _Move(
    _Pose((108, 64), (114, 107), (148, 146), (99, 111)), _Pose((107, 83), (113, 126), (148, 146), (99, 111)),
    tip: [20, 20, 20, 20], handZ: (.24, .24), look: .62, zoom: .95, //
  ),
  'goodmorning': _Move(
    _Pose((117, 44), (116, 88), (116, 146), (126, 58)), _Pose((143, 76), (101, 89), (116, 146), (140, 91)),
    handZ: (.07, .07), view: .5, look: .86, //
  ),
  'march': _Move(
    _Pose((117, 44), (116, 88), (116, 146), (104, 80)), _Pose((117, 44), (116, 88), (130, 116), (132, 66)),
    foot2: ((130, 116), (116, 146)), hand2: ((132, 66), (104, 80)), tip: [0, -25, -25, 0], footZ: .09, handZ: (.23, .23), //
  ),
  // ---------- dumbbells ----------
  'dbpress': _Move(
    _Pose((72, 101), (116, 102), (142, 146), (75, 87), (54, 100)), _Pose((72, 101), (116, 102), (142, 146), (72, 63), (54, 100)),
    handZ: (.38, .24), footZ: .2, flare: 65, view: .75, look: .7, //
  ),
  'inclinepress': _Move(
    _Pose((74, 80), (106, 111), (136, 146), (84, 66)), _Pose((74, 80), (106, 111), (136, 146), (80, 43)),
    handZ: (.36, .22), footZ: .2, flare: 65, view: .8, look: .8, //
  ),
  'dbfly': _Move(
    _Pose((72, 101), (116, 102), (142, 146), (72, 97), (54, 100)), _Pose((72, 101), (116, 102), (142, 146), (72, 64), (54, 100)),
    handZ: (.66, .09), footZ: .2, flare: 85, view: .95, look: .7, //
  ),
  'floorpress': _Move(
    _Pose((66, 134), (110, 135), (142, 140), (70, 117), (48, 132)), _Pose((66, 134), (110, 135), (142, 140), (67, 96), (48, 132)),
    handZ: (.36, .24), footZ: .13, flare: 55, view: .75, zoom: .95, look: .4, //
  ),
  'dbrow': _Move(_hinged, _Pose((140, 74), (99, 91), (114, 146), (118, 92)), handZ: (.2, .24), view: .5, look: .82),
  'dbshoulder': _Move(
    _Pose((117, 44), (116, 88), (116, 146), (121, 37)), _Pose((117, 44), (116, 88), (116, 146), (117, 7)),
    handZ: (.34, .2), flare: 70, view: .95, look: 1.05, zoom: 1.12, //
  ),
  'lateral': _Move(_standing, _Pose((117, 44), (116, 88), (116, 146), (122, 47)), handZ: (.25, .67), flare: 30, view: 1.25),
  'frontraise': _Move(_standing, _Pose((117, 44), (116, 88), (116, 146), (152, 47)), handZ: (.2, .18), view: .7),
  'reversefly': _Move(_hinged, _Pose((140, 74), (99, 91), (114, 146), (137, 76)), handZ: (.12, .66), flare: 40, view: .95, look: .82),
  'shrug': _Move(_standing, _standing, rise: .07, handZ: (.25, .25), view: -.95),
  'hammer': _Move(_Pose((116, 42), (114, 86), (114, 146), (122, 85)), _Pose((116, 42), (114, 86), (114, 146), (134, 48)), handZ: (.24, .25), view: .8),
  'overhead': _Move(
    _Pose((117, 44), (116, 88), (116, 146), (100, 33)), _Pose((117, 44), (116, 88), (116, 146), (115, 7)),
    handZ: (.05, .05), view: .55, look: 1.05, zoom: 1.12, //
  ),
  'kickback': _Move(_Pose((140, 74), (99, 91), (114, 146), (125, 97)), _Pose((140, 74), (99, 91), (114, 146), (105, 79)), handZ: (.22, .22), view: .4, look: .82),
  'dblunge': _Move(
    _Pose((117, 44), (116, 88), (120, 146), (119, 86)), _Pose((113, 70), (109, 114), (128, 146), (115, 112)),
    foot2: ((116, 146), (80, 138)), tip: [0, 0, 0, -58], handZ: (.25, .25), look: .84, //
  ),
  'bulgarian': _Move(
    _Pose((117, 47), (113, 91), (130, 146), (118, 89)), _Pose((118, 71), (107, 114), (130, 146), (120, 113)),
    foot2: ((76, 106), (76, 106)), tip: [0, 0, 195, 195], handZ: (.25, .25), look: .82, //
  ),
  'dbstepup': _Move(
    _Pose((104, 56), (102, 98), (136, 126), (104, 98)), _Pose((137, 26), (136, 68), (136, 126), (138, 68)),
    foot2: ((102, 146), (122, 118)), handZ: (.25, .25), zoom: 1.18, look: 1.05, //
  ),
  'sumo': _Move(
    _Pose((118, 46), (116, 91), (116, 146), (121, 87)), _Pose((119, 71), (107, 114), (116, 146), (123, 111)),
    handZ: (.05, .05), footZ: .34, view: 1.0, look: .84, //
  ),
  'dbcalf': _Move(
    _Pose((116, 44), (115, 88), (115, 146), (118, 86)), _Pose((117, 34), (116, 78), (118, 136), (119, 76)),
    toe: (127, 147), handZ: (.25, .25), view: .45, look: .95, //
  ),
  'pullover': _Move(
    _Pose((72, 101), (116, 102), (142, 146), (37, 95), (54, 100)), _Pose((72, 101), (116, 102), (142, 146), (72, 64), (54, 100)),
    handZ: (.05, .05), footZ: .2, view: .4, look: .7, //
  ),
  'farmer': _Move(
    _Pose((117, 42), (115, 86), (130, 144), (118, 84)), _Pose((117, 42), (115, 86), (97, 140), (118, 84)),
    foot2: ((97, 140), (130, 144)), hand2: ((118, 84), (118, 84)), tip: [8, -30, -30, 8], footZ: .08, handZ: (.26, .26), //
  ),
  'swing': _Move(
    _Pose((142, 78), (99, 92), (116, 146), (121, 108)), _Pose((116, 44), (115, 88), (116, 146), (150, 56)),
    handZ: (.045, .045), footZ: .2, view: .5, look: .86, //
  ),
  'dbthrust': _Move(
    _Pose((67, 95), (98, 126), (136, 146), (99, 112)), _Pose((63, 103), (107, 106), (136, 146), (106, 99)),
    handZ: (.1, .1), footZ: .15, look: .6, //
  ),
  'thruster': _Move(
    _Pose((128, 72), (98, 112), (118, 146), (136, 72)), _Pose((117, 44), (116, 88), (118, 146), (118, 7)),
    handZ: (.31, .22), footZ: .18, flare: 45, view: .75, look: 1, zoom: 1.12, //
  ),
  // ---------- barbell ----------
  'bbsquat': _Move(
    _Pose((118, 44), (116, 88), (118, 146), (113, 39)), _Pose((131, 72), (97, 112), (118, 146), (127, 63)),
    handZ: (.4, .4), footZ: .18, flare: 95, look: .9, zoom: 1.08, //
  ),
  'bbbench': _Move(
    _Pose((72, 101), (116, 102), (142, 146), (76, 88), (54, 100)), _Pose((72, 101), (116, 102), (142, 146), (72, 63), (54, 100)),
    handZ: (.36, .36), footZ: .2, flare: 60, view: .75, look: .7, zoom: 1.05, //
  ),
  'deadlift': _Move(
    _Pose((135, 85), (98, 108), (116, 146), (131, 118)), _Pose((116, 44), (115, 88), (116, 146), (121, 84)),
    handZ: (.26, .26), footZ: .12, view: .6, look: .85, zoom: 1.08, //
  ),
  'ohp': _Move(
    _Pose((117, 44), (116, 88), (116, 146), (128, 46)), _Pose((117, 44), (116, 88), (116, 146), (117, 7)),
    handZ: (.27, .27), flare: 25, view: .75, look: 1.05, zoom: 1.15, //
  ),
  'bbrow': _Move(_hinged, _Pose((140, 74), (99, 91), (114, 146), (121, 91)), handZ: (.28, .28), flare: 20, view: .6, look: .8, zoom: 1.05),
  'hipthrust': _Move(
    _Pose((67, 95), (98, 126), (136, 146), (100, 113)), _Pose((63, 103), (107, 106), (136, 146), (107, 99)),
    handZ: (.3, .3), footZ: .15, view: .95, look: .6, zoom: 1.05, //
  ),
  'bbcurl': _Move(_Pose((116, 42), (114, 86), (114, 146), (122, 85)), _Pose((116, 42), (114, 86), (114, 146), (134, 48)), handZ: (.23, .23), view: .75, zoom: 1.05),
  // ---------- machines, cables and bars ----------
  'legext': _Move(
    _Pose((82, 52), (86, 98), (113, 131), (104, 92)), _Pose((82, 52), (86, 98), (146, 100), (104, 92)),
    tip: [-10, 62, -10, 62], handZ: (.24, .24), view: .8, look: .75, //
  ),
  'seatedcalf': _Move(
    _Pose((92, 68), (90, 113), (120, 142), (112, 102)), _Pose((92, 68), (90, 113), (121, 131), (112, 94)),
    toe: (131, 140), handZ: (.13, .13), view: .75, look: .7, //
  ),
  'pecdeck': _Move(
    _Pose((90, 62), (90, 108), (118, 146), (98, 64)), _Pose((90, 62), (90, 108), (118, 146), (123, 64)),
    handZ: (.64, .07), footZ: .17, flare: 75, view: 1.0, zoom: 1.12, look: .9, //
  ),
  'pullup': _Move(
    _Pose((112, 27), (112, 71), (98, 125), (112, 5)), _Pose((106, 6), (111, 50), (95, 104), (112, 5)),
    tip: [-60, -60, -60, -60], handZ: (.34, .34), flare: 70, view: -.9, look: 1.2, zoom: 1.22, //
  ),
  'kneeraise': _Move(
    _Pose((112, 27), (112, 71), (110, 129), (112, 5)), _Pose((108, 28), (113, 71), (134, 95), (112, 5)),
    tip: [-55, -20, -55, -20], handZ: (.3, .3), flare: 50, view: .7, look: 1.15, zoom: 1.2, //
  ),
  'dips': _Move(
    _Pose((114, 23), (113, 67), (92, 112), (114, 70)), _Pose((126, 44), (112, 86), (90, 130), (114, 70)),
    tip: [-70, -70, -70, -70], handZ: (.3, .3), view: .65, look: 1.05, zoom: 1.18, //
  ),
  'invrow': _Move(
    _Pose((74, 112), (116, 125), (172, 142), (94, 82)), _Pose((86, 86), (123, 110), (172, 142), (94, 82)),
    knee: 1, tip: [75, 75, 75, 75], handZ: (.32, .32), flare: 55, look: .55, zoom: 1.05, //
  ),
  'cablecurl': _Move(_Pose((112, 42), (110, 86), (110, 146), (121, 84)), _Pose((112, 42), (110, 86), (110, 146), (130, 48)), handZ: (.15, .15), view: .65, zoom: 1.18, look: .95),
  'straightarm': _Move(_Pose((124, 47), (111, 89), (111, 146), (154, 33)), _Pose((124, 47), (111, 89), (111, 146), (126, 85)), handZ: (.2, .2), view: .6, zoom: 1.2, look: .98),
  'pullthrough': _Move(
    _Pose((142, 78), (99, 92), (116, 146), (119, 108)), _Pose((116, 44), (115, 88), (116, 146), (121, 86)),
    handZ: (.05, .05), footZ: .22, view: .5, zoom: 1.15, look: .8, //
  ),
  'backext': _Move(
    _Pose((136, 132), (111, 96), (70, 137), (130, 124)), _Pose((142, 65), (111, 96), (70, 137), (143, 84)),
    tip: [-45, -45, -45, -45], handZ: (.07, .07), view: .55, look: .75, //
  ),
  'cablefly': _Move(
    _Pose((120, 45), (114, 88), (130, 146), (113, 52)), _Pose((120, 45), (114, 88), (130, 146), (150, 62)),
    foot2: ((100, 145), (100, 145)), tip: [0, 0, -12, -12], handZ: (.66, .06), flare: 70, view: 1.0, zoom: 1.12, //
  ),
  'abductor': _Move(
    _Pose((84, 65), (92, 109), (126, 143), (102, 106)), _Pose((84, 65), (92, 109), (126, 143), (102, 106)),
    footZ: .07, footZ2: .4, handZ: (.27, .27), view: 1.15, zoom: 1.08, look: .7, //
  ),
  'adductor': _Move(
    _Pose((84, 65), (92, 109), (126, 143), (102, 106)), _Pose((84, 65), (92, 109), (126, 143), (102, 106)),
    footZ: .4, footZ2: .07, handZ: (.27, .27), view: 1.15, zoom: 1.08, look: .7, //
  ),
};

const _holdMore = <String, (double, double)>{
  'squat': (180, .1), 'splitsquat': (90, .4), 'lunge': (90, .4), 'wallsit': (180, .1), 'kneepushup': (180, 0), 'floorpushup': (180, 0), //
  'pike': (180, 0), 'climber': (180, 0), 'birddog': (180, 0), 'superman': (180, .05), 'pronepull': (180, .3), 'crunch': (90, .2), //
  'reversecrunch': (180, .05), 'legraise': (180, .05), 'onelegbridge': (180, .05), 'goodmorning': (90, .2), 'march': (90, .5), 'dip': (180, .7), //
  'dbpress': (175, 1), 'inclinepress': (175, 1), 'floorpress': (175, 1), 'dbfly': (90, 1), 'dbshoulder': (175, 1), 'lateral': (175, 1), 'frontraise': (175, 1), //
  'overhead': (60, .8), 'sumo': (60, .9), 'pullover': (60, .8), 'swing': (175, 1), 'dbthrust': (175, .8), 'bbsquat': (175, 1), 'bbbench': (175, 1), //
  'deadlift': (175, 1), 'ohp': (175, 1), 'bbrow': (175, 1), 'hipthrust': (175, 1), 'bbcurl': (0, 1), 'pullup': (175, 1), 'kneeraise': (175, 1), 'invrow': (175, 1), //
  'cablecurl': (0, 1), 'straightarm': (175, .9), 'thruster': (120, 1), 'backext': (90, .2), 'seatedcalf': (175, .8), //
};

/// Hands that stay on the floor, a bar or a machine.
const _fixedMore = {
  'kneepushup', 'floorpushup', 'pike', 'climber', 'birddog', 'reversecrunch', 'legraise', 'onelegbridge', 'dip', 'wallsit', 'legext', 'seatedcalf', //
  'pullup', 'kneeraise', 'dips', 'invrow', 'dbthrust', 'hipthrust', 'abductor', 'adductor',
};

/// Hands flat on the floor.
const _flatHands = {'pushup', 'kneepushup', 'floorpushup', 'pike', 'climber', 'birddog'};

const _downMore = {'squat', 'splitsquat', 'lunge', 'kneepushup', 'floorpushup', 'pike', 'dip', 'goodmorning', 'dblunge', 'bulgarian', 'sumo', 'bbsquat', 'dips'};

/// Moves that repeat in a circle, like walking.
const _rounds = {'walk', 'bike', 'cross', 'march', 'climber', 'farmer'};

/// A barbell along z with a plate on each side.
Node barbell(Mats m) {
  final n = Node()..add(rod(m.steel, .015)..rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0))..scale = Vector3(.015, 1.75, .015));
  for (final s in [-1.0, 1.0]) {
    n.add(plate(m, .2, .06)..rotation = axes(Vector3(0, 0, s), Vector3(1, 0, 0))..position = Vector3(0, 0, s * .72));
    n.add(part(lathe([(0, -.02), (.034, -.02), (.034, .02), (0, .02)]), m.steel, Vector3(0, 0, s * .665))..rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0)));
  }
  return n;
}

extension _MoreGear on Trainer {
  void _twoBells() {
    _load = _add(Node());
    _load2 = _add(Node());
    _updates.add((n) {
      _load!.position = n.handL;
      _load2!.position = n.handR;
    });
  }

  /// One dumbbell held by both hands, standing on end when [up].
  void _oneBell({bool up = true, double drop = 0}) {
    _load = _add(Node());
    _updates.add((n) => _load!
      ..position = n.hands + Vector3(0, -drop, 0)
      ..rotation = up ? axes(Vector3(1, 0, 0), Vector3(0, 0, 1)) : Quaternion.identity());
  }

  void _loaded() {
    final b = _add(barbell(m));
    _updates.add((n) => b.position = Vector3(n.hands.x, n.hands.y, 0));
  }

  /// A flat bench from [x] to [x] + [w] with its top at [y].
  void _bench(double x, double w, [double y = 109, double depth = .36]) {
    _box(x, y, w, 7, depth, m.pad);
    for (final a in [x + 7, x + w - 7]) {
      _tube([(a, y + 6), (a, 147)], 0, .026);
      between(_add(rod(m.frame, .024)), _at((a, 147), -.24), _at((a, 147), .24));
    }
  }

  /// A cable tower at [x], with the wheel at [end]. The cable goes to the hands.
  void _tower(double x, P2 end, {double bar = .08}) {
    for (final z in [-.16, .16]) {
      _tube([(x, 147), (x, 0)], z, .024);
    }
    between(_add(rod(m.frame, .024)), _at((x, 1), -.18), _at((x, 1), .18));
    _box(x - 21, 144, 42, 5, .5, m.frame);
    if ((end.$1 - x).abs() > 10) _tube([(x, end.$2 - 4), (end.$1, end.$2 - 4)], 0, .024);
    _pulley(end.$1, end.$2);
    _link(m.darkSteel, .006, (n) => (_at(end), n.hands));
    if (bar > 0) _bar(bar);
  }

  /// A bar across at [p] on two posts.
  void _highBar(P2 p, [double wide = .62]) {
    for (final z in [-wide, wide]) {
      _tube([(p.$1, 147), p], z, .028);
      _tube([(p.$1 - 24, 147), (p.$1 + 24, 147)], z, .028);
    }
    between(_add(rod(m.darkSteel, .019)), _at(p, -wide - .02), _at(p, wide + .02));
  }

  void _more_() {
    switch (id) {
      case 'kneepushup' || 'birddog':
        _box(20, 147, 200, 3, .72, m.pad, 0, .01);
      case 'superman' || 'pronepull' || 'crunch' || 'reversecrunch' || 'legraise' || 'onelegbridge':
        _mat2();
      case 'floorpress':
        _mat2();
        _twoBells();
      case 'wallsit':
        _box(80, 8, 5, 141, 1.1, m.frame);
      case 'dip':
        _bench(52, 50, 114, .7);
      case 'dbpress' || 'dbfly':
        _bench(46, 80);
        _twoBells();
      case 'inclinepress':
        _add(part(roundBox(.09, .92, .36, .03), m.pad, _at((82, 97))))..rotation = axes(Vector3(-.7, .7, 0), Vector3(1, 0, 0));
        _box(96, 118, 26, 7, .36, m.pad);
        for (final a in [(72.0, 96.0), (112.0, 124.0)]) {
          _tube([(a.$1, a.$2 + 6), (a.$1, 147)], 0, .026);
          between(_add(rod(m.frame, .024)), _at((a.$1, 147), -.24), _at((a.$1, 147), .24));
        }
        _tube([(72, 147), (112, 147)], 0, .026);
        _twoBells();
      case 'dbrow' || 'dbshoulder' || 'lateral' || 'frontraise' || 'reversefly' || 'shrug' || 'hammer' || 'kickback' || 'dblunge' || 'dbcalf' || 'farmer' || 'thruster':
        _twoBells();
      case 'bulgarian':
        _bench(52, 34, 113, .7);
        _twoBells();
      case 'dbstepup':
        _box(116, 131, 60, 18, .62, m.pad, 0, .03);
        _box(117, 129.6, 58, 2, .58, m.cover, 0, .01);
        _twoBells();
      case 'overhead' || 'sumo':
        _oneBell(drop: id == 'sumo' ? .06 : 0);
      case 'pullover':
        _bench(46, 80);
        _oneBell();
      case 'swing':
        _oneBell(up: false);
      case 'dbthrust':
        _bench(44, 36, 104, .8);
        _oneBell(up: false, drop: .02);
      case 'bbsquat' || 'deadlift' || 'ohp' || 'bbrow' || 'bbcurl':
        _loaded();
      case 'hipthrust':
        _bench(44, 36, 104, .8);
        _loaded();
      case 'bbbench':
        _bench(46, 80);
        for (final z in [-.52, .52]) {
          _tube([(58, 147), (58, 72)], z, .026);
          _tube([(44, 147), (80, 147)], z, .026);
        }
        _loaded();
      case 'legext':
        for (final z in [-.17, .17]) {
          _tube([(68, 40), (74, 112), (112, 112)], z);
          _tube([(82, 112), (82, 147)], z);
          _tube([(62, 147), (132, 147)], z);
        }
        _box(66, 36, 7, 62, .38, m.pad).rotation = axes(Vector3(-.08, 1, 0), Vector3(1, 0, 0));
        _seat(72, 106, 44);
        final roll = _add(part(lathe([(0, -.2), (.055, -.2), (.06, -.19), (.06, .19), (.055, .2), (0, .2)]), m.cover))..rotation = axes(Vector3(0, 0, 1), Vector3(1, 0, 0));
        for (final z in [-.23, .23]) {
          _link(m.frame, .02, (n) => (_at((115, 104), z), Vector3(roll.position.x, roll.position.y, z)));
        }
        _updates.add((n) {
          // On the front of the shins, just above the feet.
          final shin = (n.feet - _at((115, 102))).normalized();
          roll.position = n.feet - shin * .05 + Vector3(-shin.y, shin.x, 0) * .115;
        });
        _stack(186);
      case 'seatedcalf':
        _seat(72, 121, 34);
        _tube([(88, 127), (88, 147)], 0, .03);
        _tube([(70, 147), (196, 147)], 0, .03);
        _box(122, 143, 26, 6, .5, m.cover);
        final pad = _add(part(roundBox(.2, .09, .5, .035), m.pad));
        _updates.add((n) => pad.position = Vector3(_x(112), n.feet.y + .53, 0));
        _link(m.frame, .024, (n) => (pad.position + Vector3(.08, 0, 0), _at((160, 92))));
        _tube([(160, 147), (160, 92)], 0, .028);
        _stack(190);
      case 'pecdeck':
        _box(76, 30, 7, 80, .4, m.pad);
        _seat(76, 116, 38);
        _tube([(72, 147), (72, 14), (92, 14)], 0, .03);
        _tube([(88, 122), (88, 147)], 0, .03);
        _tube([(64, 147), (190, 147)], 0, .028);
        between(_add(rod(m.frame, .024)), _at((92, 14), -.3), _at((92, 14), .3));
        for (final right in [false, true]) {
          final z = right ? -.3 : .3;
          _link(m.frame, .022, (n) {
            final h = right ? n.handR : n.handL;
            return (_at((92, 14), z), Vector3(h.x, h.y + .16, h.z));
          });
          _link(m.darkSteel, .02, (n) {
            final h = right ? n.handR : n.handL;
            return (h - Vector3(0, .09, 0), h + Vector3(0, .17, 0));
          });
        }
        _stack(190);
      case 'pullup' || 'kneeraise':
        _highBar((112, 0));
      case 'dips':
        for (final z in [-.3, .3]) {
          _tube([(84, 147), (84, 75), (150, 75), (150, 147)], z, .024);
        }
        between(_add(rod(m.frame, .024)), _at((150, 147), -.3), _at((150, 147), .3));
        between(_add(rod(m.frame, .024)), _at((84, 147), -.3), _at((84, 147), .3));
      case 'invrow':
        _highBar((94, 77), .7);
        _box(156, 146, 44, 3, .7, m.pad, 0, .01);
      case 'cablecurl':
        _tower(172, (166, 138));
        _stack(194);
      case 'straightarm':
        _tower(182, (170, 8), bar: .1);
        _stack(204);
      case 'pullthrough':
        _tower(50, (58, 134), bar: .02);
        _stack(8);
      case 'backext':
        _add(part(roundBox(.1, .34, .42, .04), m.pad, _at((112, 107))))..rotation = axes(Vector3(.7, .7, 0), Vector3(1, 0, 0));
        _tube([(114, 110), (126, 147)], 0, .03);
        _tube([(114, 112), (72, 147)], 0, .03);
        _tube([(56, 147), (140, 147)], 0, .03);
        between(_add(rod(m.pad, .045)), _at((76, 128), -.24), _at((76, 128), .24));
        _box(58, 140, 5, 14, .44, m.cover).rotation = axes(Vector3(.7, .7, 0), Vector3(1, 0, 0));
      case 'cablefly':
        for (final right in [false, true]) {
          final z = right ? -1.15 : 1.15;
          _tube([(96, 147), (96, 4)], z, .03);
          _tube([(80, 147), (112, 147)], z, .03);
          _link(m.darkSteel, .006, (n) => (_at((96, 30), z), right ? n.handR : n.handL));
        }
        between(_add(rod(m.frame, .03)), _at((96, 2), -1.17), _at((96, 2), 1.17));
        _grips(Vector3(0, 1, 0));
      case 'abductor' || 'adductor':
        _add(part(roundBox(.09, .8, .42, .03), m.pad, _at((77, 80))))..rotation = axes(Vector3(-.18, .98, 0), Vector3(1, 0, 0));
        _seat(76, 116, 36);
        _tube([(90, 122), (90, 147)], 0, .03);
        _tube([(66, 147), (190, 147)], 0, .028);
        final outer = id == 'abductor';
        for (final right in [false, true]) {
          final s = right ? -1.0 : 1.0, pad = _add(part(roundBox(.24, .13, .06, .025), m.cover));
          _updates.add((n) {
            final f = right ? n.footR : n.footL;
            // Next to the knee: outside to push out, inside to push in.
            pad.position = Vector3(f.x - .06, f.y + .36, f.z * 1.12 + s * (outer ? .1 : -.075));
          });
          _link(m.frame, .02, (n) => (_at((118, 140), s * .05), pad.position + Vector3(0, -.05, 0)));
        }
        _stack(190);
    }
  }
}
