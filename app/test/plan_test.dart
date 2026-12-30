// The larger set of exercises, the plan for every kind of equipment, 12 weeks, pounds and workouts typed in by hand.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:first_rep/bridge_stub.dart';
import 'package:first_rep/coach.dart' as c;
import 'package:first_rep/data.dart';
import 'package:first_rep/guides.dart';
import 'package:first_rep/models.dart';
import 'package:first_rep/muscles.dart';
import 'package:first_rep/screens/form.dart';
import 'package:first_rep/screens/more.dart';
import 'package:first_rep/screens/pages.dart';
import 'package:first_rep/screens/sheets.dart';
import 'package:first_rep/state.dart';
import 'package:first_rep/theme.dart';
import 'package:first_rep/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Brightness, MaterialApp, UniqueKey, Widget;

final _today = c.ymd(DateTime.now());
Map<String, dynamic> _p([Map<String, dynamic> more = const {}]) => {
  'name': 'Asha', 'age': 34, 'sex': 'f', 'height': 164, 'weight': 70, 'goal': 'muscle', 'active': 'mid', 'days': [0, 2, 4], 'mins': 45, 'start': _today, 'limits': <String>[], 'health': false, 'diet': 'veg', 'cuisine': 'indian', ...more, //
};
Profile _of([Map<String, dynamic> more = const {}]) => Profile.from('a1', _p(more));
Session _s(String date, int at, [String id = 'row', double w = 15, int r = 12]) =>
    Session.from('s_a1_$at', {'date': date, 'at': at, 'type': 'full', 'title': 'x', 'mins': 40, 'ex': [{'id': id, 'sets': [{'w': w, 'r': r}, {'w': w, 'r': r}]}]});

void _open([Map<String, dynamic> more = const {}]) {
  memory
    ..clear()
    ..['firstrep.v1'] = jsonEncode({'p_a1': _p(more)})
    ..['firstrep.device'] = jsonEncode({'active': 'a1'});
  app.open();
}

Future<void> _show(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(393, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(key: UniqueKey(), theme: themeFor(Brightness.light), home: page));
  await t.pump(const Duration(seconds: 1));
}

void main() {
  test('every exercise is complete', () {
    expect(exercises.length, 80);
    for (final e in exercises.entries) {
      final x = e.value;
      for (final k in ['n', 'de', 'unit', 'works', 'setup', 'do', 'err', 'avoid']) {
        expect(x[k], isNotNull, reason: '${e.key} $k');
      }
      expect(gears.keys, contains(gearOf(e.key)));
      expect((x['avoid'] as List).every(bodyLimits.containsKey), true, reason: e.key);
      if (x['harder'] != null) expect(exercises.keys, contains(x['harder']), reason: e.key);
      if (x['unit'] == 'kg') expect(x['step'], isNotNull, reason: e.key);
    }
    for (final id in [...exercises.keys, ...cardioMachines.keys]) {
      expect(File('assets/moves/$id.webp').existsSync(), true, reason: id);
    }
    expect(care.keys.toSet(), muscles.keys.toSet());
    expect({for (final e in exercises.values) e['n']}.length, exercises.length);
  });

  test('plans use only what is there and nothing that hurts', () {
    for (final gear in gears.keys) {
      for (final exp in experience.keys) {
        for (final focus in focuses.keys) {
          for (final limits in [<String>[], ['knee'], ['back'], ['shoulder'], ['wrist'], bodyLimits.keys.toList()]) {
            for (final days in [[0], [0, 3], [0, 1, 3, 4], [0, 1, 2, 3, 4]]) {
              final p = _of({'gear': gear, 'exp': exp, 'focus': focus, 'limits': limits.where(bodyLimits.containsKey).toList(), 'days': days});
              final weeks = c.program(p, const [], _today);
              expect(weeks.length, 12);
              expect(weeks.where((w) => w.now).single.n, 1);
              for (final w in weeks) {
                expect(w.workouts.length, days.length);
                for (final k in w.workouts.where((k) => k.type != 'cardio')) {
                  final why = '$gear $exp $focus $limits ${k.title}';
                  expect(k.items.length, greaterThanOrEqualTo(limits.length > 1 ? 1 : 3), reason: why);
                  expect({for (final i in k.items) i.id}.length, k.items.length, reason: why);
                  for (final i in k.items) {
                    expect(hasGear(gear, i.id) && c.allowed(p, i.id), true, reason: '$why ${i.id}');
                    if (unitOf(i.id) == 'kg') expect(i.load.w, greaterThanOrEqualTo(c.lightest(exercises[i.id]!)), reason: '$why ${i.id}');
                  }
                }
              }
            }
          }
        }
      }
    }
  });

  test('experience skips phases and focus adds sets', () {
    expect([for (final e in ['new', 'mid', 'long']) c.phaseFor(_of({'exp': e}), 0).id], ['learn', 'build', 'push']);
    double legs(String f) => c.program(_of({'focus': f, 'exp': 'mid'}), const [], _today).first.muscles['glutes'] ?? 0;
    expect(legs('lower'), greaterThan(legs('even')));
    double chest(String f) => c.program(_of({'focus': f, 'exp': 'mid'}), const [], _today).first.muscles['chest'] ?? 0;
    expect(chest('upper'), greaterThan(chest('even')));
  });

  test('12 weeks move on with the workouts done', () {
    final done = [for (var i = 0; i < 37; i++) _s(c.addDays(_today, -80 + 2 * i), i)];
    final weeks = c.program(_of(), done, _today);
    expect(weeks.length, 12);
    expect(weeks.first.n, 13);
    expect(weeks.singleWhere((w) => w.now).n, 13);
    expect(c.program(_of(), done.take(4).toList(), _today).singleWhere((w) => w.now).n, 2);
  });

  test('swaps fit, and a swap can be swapped again', () {
    final p = _of({'gear': 'db', 'limits': ['knee']});
    for (final id in exercises.keys) {
      for (final s in c.swapsFor(p, id)) {
        expect(s != id && hasGear('db', s) && c.allowed(p, s), true, reason: '$id $s');
      }
    }
    _open();
    app.swap('row', 'dbrow');
    expect(c.baseOf(app.me, 'dbrow'), 'row');
    expect(plannedIds(), contains('dbrow'));
    expect(plannedIds(), isNot(contains('row')));
    // A swap that needs a gym is left out when the gym is gone.
    app.swap('curl', 'cablecurl');
    app.saveProfile('a1', {...app.me.toJson(), 'gear': 'none'}, newWeight: false);
    expect(plannedIds().every((id) => hasGear('none', id)), true);
  });

  test('pounds are only a way to show kilograms', () {
    _open({'lb': true});
    expect(massUnit, 'lb');
    expect(mass(20 * .45359237), '20');
    app.start('good', 'full');
    for (final g in app.live!.log.where((g) => unitOf(g.id) == 'kg')) {
      final lb = g.sets.first.w / .45359237, step = stepOf(g.id) / .45359237;
      expect((lb / step - (lb / step).round()).abs(), lessThan(1e-6), reason: '${g.id} $lb');
    }
    // One step up never becomes two.
    app.setLive(null);
    app.addPast(date: c.addDays(_today, -2), type: 'full', title: 'x', mins: 40, ex: [('legpress', [(w: 40 * .45359237, r: 15)])]);
    expect(mass(onRack('legpress', 25)), '50');
    app.usePounds(false);
    expect(massUnit, 'kg');
    expect(mass(20), '20');
  });

  test('a workout typed in by hand counts', () {
    _open();
    final d = c.addDays(_today, -3);
    app.addPast(date: d, type: 'full', title: 'Full body', mins: 45, ex: [('goblet', [(w: 10, r: 10), (w: 10, r: 10)])]);
    app.addPast(date: d, type: 'cardio', title: 'Easy cardio', mins: 30, ex: const []);
    expect(app.sessions.length, 2);
    expect(app.sessions.first.ex.single.sets.length, 2);
    expect(c.past(app.sessions, 'goblet').length, 1);
    app.open();
    expect(app.sessions.length, 2);
  });

  test('streak, weeks and kilograms', () {
    final m = c.monday(_today);
    final all = [_s(c.addDays(m, -21), 1), _s(c.addDays(m, -14), 2), _s(c.addDays(m, -7), 3)];
    expect(c.streak(all, _today), 3); // this week is still open
    expect(c.streak([...all, _s(m, 4)], _today), 4);
    expect(c.streak([all.first], _today), 0);
    expect(c.weekCounts(all, _today), [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 0]);
    expect(c.volume([_s(m, 1)], _today), 360);
    expect(c.volume([_s(m, 1, 'dbrow', 10, 10)], _today), 400); // per hand
    expect(c.oneRep((w: 30, r: 1)), 30);
    expect(c.oneRep((w: 30, r: 10)), 40);
  });

  test('search finds what people type', () {
    expect(findExercises('pushup'), contains('pushup'));
    expect(findExercises('kniebeuge').length, greaterThan(2));
    expect(findExercises('ruckenstrecker'), findExercises('Rückenstrecker'));
    expect(findExercises('biceps').first, isNotNull);
    expect(findExercises('zzz'), isEmpty);
  });

  test('sharing and printing hold nothing about the person', () {
    _open();
    final weeks = c.program(app.me, app.sessions, app.today);
    for (final t in [planCard(weeks.first), planHtml(weeks)]) {
      expect(t.contains('Asha') || t.contains('70'), false);
      expect(t, contains(nameOf(weeks.first.workouts.first.items.first.id)));
    }
  });

  testWidgets('new pages open', (t) async {
    _open({'gear': 'db'});
    app.addPast(date: c.addDays(_today, -9), type: 'full', title: 'x', mins: 40, ex: [('dbrow', [(w: 10, r: 10)])]);
    app.addPast(date: c.addDays(_today, -2), type: 'full', title: 'x', mins: 40, ex: [('dbrow', [(w: 12, r: 10)])]);
    await _show(t, const ProgramPage());
    expect(find.text('Your 12 weeks'), findsOneWidget);
    await t.tap(find.text('9'));
    await t.pump();
    expect(find.textContaining('Week 9'), findsWidgets);
    await _show(t, const ExercisePage('dbrow'));
    expect(find.text('+20%'), findsOneWidget);
    await _show(t, const ExercisePage('bbsquat'));
    await t.tap(find.text('Use this in my plan'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Not in this plan'), findsOneWidget);
    await _show(t, const QuestionsPage());
    await _show(t, const ShelfPage());
    expect(find.text('Read it'), findsOneWidget);
    await _show(t, const CardioPage());
    expect(find.text('Walk briskly'), findsOneWidget);
    await _show(t, const PastPage());
    await t.tap(find.text('Save workout'));
    await t.pump();
    expect(find.textContaining('Add at least one'), findsOneWidget);
    await _show(t, ProfileForm(edit: app.me));
    expect(t.takeException(), isNull);
  });
}
