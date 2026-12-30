// Data from the first web version must open, and a whole workout must save in the same shape.
import 'dart:convert';
import 'dart:ui' show Size;

import 'package:first_rep/bridge_stub.dart';
import 'package:first_rep/coach.dart' as c;
import 'package:first_rep/data.dart';
import 'package:first_rep/main.dart';
import 'package:first_rep/muscles.dart';
import 'package:first_rep/screens/body.dart';
import 'package:first_rep/screens/pages.dart';
import 'package:first_rep/state.dart';
import 'package:first_rep/theme.dart';
import 'package:first_rep/three/trainer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Brightness, MaterialApp;

final _today = c.ymd(DateTime.now());
Map<String, dynamic> _docs() => {
  'p_a1': {'name': 'Asha', 'age': 34, 'sex': 'f', 'height': 164, 'weight': 70.5, 'target': null, 'goal': 'muscle', 'active': 'low', 'days': [0, 1, 2, 3, 4], 'mins': 45, 'start': c.addDays(_today, -20), 'limits': ['knee'], 'health': false, 'cleared': false, 'diet': 'veg', 'cuisine': 'indian', 'ticks': {'pack': true}, 'kit': {'shoes': true}, 'swaps': {}, 'u': 1},
  's_a1_1': {'date': c.addDays(_today, -2), 'at': 1, 'type': 'full', 'title': 'Full body A', 'mins': 40, 'cardio': 0, 'u': 1, 'ex': [{'id': 'row', 'eff': 'ok', 'pain': false, 'sets': [{'w': 15, 'r': 12}, {'w': 15, 'r': 12}]}]},
  's_a1_2': {'gone': true, 'u': 2},
  'w_a1_${c.addDays(_today, -7)}': {'kg': 71, 'u': 1},
};

void main() {
  setUp(() {
    memory
      ..clear()
      ..['firstrep.v1'] = jsonEncode(_docs())
      ..['firstrep.device'] = jsonEncode({'active': 'a1'});
    app.open();
  });

  test('opens data saved by the first version', () {
    expect(app.me.name, 'Asha');
    expect(app.me.weight, 71);
    expect(app.me.kit['shoes'], true);
    expect(app.sessions.single.ex.single.sets.first, (w: 15.0, r: 12));
  });

  test('the 3D trainer follows the profile', () {
    expect(app.woman, true);
    Map<String, dynamic> now() => app.me.toJson();
    app.saveProfile('a1', {...now(), 'sex': 'm'}, newWeight: false);
    expect(app.woman, false);
    app.saveProfile('a1', {...now(), 'sex': 'x', 'trainer': 'm'}, newWeight: false);
    expect(app.woman, false);
    app.saveProfile('a1', {...now(), 'trainer': 'f'}, newWeight: false);
    expect(app.woman, true);
  });

  test('a workout survives a restart and saves', () {
    app.start('good', 'full');
    app.edit((l) => l.log.first.sets.first..ok = true..w = 20);
    app.open();
    expect(app.training, true);
    expect(app.live!.log.first.sets.first.ok, true);
    final f = app.finish()!;
    expect(f.sets, 1);
    final saved = jsonDecode(memory['firstrep.v1']!) as Map;
    final s = saved.entries.lastWhere((e) => e.key.startsWith('s_a1_') && e.value['date'] == _today).value;
    expect(s['ex'][0]['sets'], [{'w': 20, 'r': app.sessions.last.ex.first.sets.first.r}]);
    expect(memory['firstrep.live'], null);
  });

  test('a workout without sets is not saved', () {
    app.start('good', 'full');
    expect(app.finish(), null);
    expect(app.training, true);
  });

  test('backup goes out and in', () {
    final t = app.store.exportText();
    memory.clear();
    app.open();
    expect(app.hasProfile, false);
    expect(app.store.importText(t), 3);
    app.load();
    expect(app.me.name, 'Asha');
    expect(app.sessions.length, 1);
    expect(() => app.store.importText('{"app":"other"}'), throwsFormatException);
  });

  test('broken saved data does not stop the app', () {
    memory['firstrep.v1'] = '{"p_x":{"name":5,"age":"abc","days":"no","goal":"fly","swaps":{"row":"nope"}},"s_x_1":{"ex":[{"id":"nope"},7]},"w_x_bad":{"kg":70}}';
    memory['firstrep.live'] = '{"w":1}';
    app.open();
    expect(app.me.goal, 'health');
    expect(app.sessions.single.ex, isEmpty);
    expect(app.live, null);
  });

  test('every exercise and cardio machine has a 3D movement', () {
    for (final id in [...exercises.keys, ...cardioMachines.keys]) {
      expect(hasMove(id), true, reason: id);
    }
  });

  test('every exercise and cardio machine names its muscles', () {
    for (final id in [...exercises.keys, ...cardioMachines.keys]) {
      expect(workOf(id), isNotEmpty, reason: id);
      if (id != 'walk') expect(workOf(id).first.$2, 3, reason: '$id has no main muscle');
      expect(gain[id], isNotNull, reason: id);
      expect(workOf(id).every((x) => muscles.containsKey(x.$1)), true, reason: id);
    }
  });

  test('labels say what the main muscles do', () {
    // A squat, a hip hinge and a push-up start by going down, so the muscles lengthen first.
    for (final id in ['goblet', 'rdl', 'pushup', 'squat', 'lunge', 'bbsquat', 'dips', 'dblunge']) {
      expect(startsDown(id), true, reason: id);
    }
    for (final id in exercises.keys) {
      expect(startsDown(id) && holdsStill(id), false, reason: id);
    }
    // Presses and pulls start with the contraction.
    for (final id in ['curl', 'row', 'latpull', 'legpress', 'bbbench', 'dbpress', 'pullup']) {
      expect(startsDown(id), false, reason: id);
    }
  });

  test('the body map counts the last 7 days only', () {
    final s = app.sessions.single;
    expect(weekSets([s], _today)['lats'], 2);
    expect(weekSets([s], c.addDays(_today, 4))['lats'], 2);
    expect(weekSets([s], c.addDays(_today, 5)), isEmpty);
  });

  testWidgets('shows the muscles of an exercise and the body map', (t) async {
    t.view.physicalSize = const Size(393, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: themeFor(Brightness.light), home: const ExercisePage('row')));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Main work'), findsWidgets);
    await t.tap(find.text(muscles['lats']!.name));
    await t.pump();
    expect(find.textContaining(muscles['lats']!.de), findsOneWidget);
    await t.pumpWidget(MaterialApp(theme: themeFor(Brightness.light), home: const BodyPage()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('My week'));
    await t.pump();
    expect(find.text('2 sets'), findsWidgets);
    await t.tap(find.text(muscles['lats']!.name));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Show all muscles'), findsOneWidget);
  });

  testWidgets('shows the person and their week', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const FirstRep());
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Asha'), findsWidgets);
    expect(find.textContaining('this week'), findsWidgets);
    await t.tap(find.text('Me'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Body weight'), findsOneWidget);

    // Ticking something you own shows at once.
    await t.tap(find.text('Bag'));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('1 of '), findsOneWidget);
    await t.ensureVisible(find.text('Two sets of sportswear'));
    await t.pump();
    await t.tap(find.text('Two sets of sportswear'));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('2 of '), findsOneWidget);
  });
}
