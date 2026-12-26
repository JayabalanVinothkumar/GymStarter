// The rules must give the same answers as the first web version did.
// first_version.json holds 120 random profiles and histories with its answers.
import 'dart:convert';
import 'dart:io';

import 'package:first_rep/coach.dart' as c;
import 'package:first_rep/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final f = jsonDecode(File('test/fixtures/first_version.json').readAsStringSync());
  final today = f['today'] as String;
  Object? norm(Object? v) => jsonDecode(jsonEncode(v), reviver: (_, x) => x is num ? x.toDouble() : x);

  test('same answers as the first version', () {
    for (final (i, k) in (f['cases'] as List).indexed) {
      final p = Profile.from('t', k['p']), want = k['want'], why = 'case $i';
      final ss = [for (final s in k['ss']) Session.from('s', s)];
      final ws = [for (final w in k['ws']) Weight('w', w['date'], (w['kg'] as num).toDouble())];
      final got = [
        for (final t in c.slots(p, c.phase(c.lifts(ss).length)).toSet())
          () {
            final w = c.workout(p, ss, t, k['feel'], today);
            return {'type': t, 'title': w.title, 'cardio': w.cardio, 'warm': w.warm, 'min': c.minutes(w),
                'items': [for (final i in w.items) i.toJson()]};
          }(),
      ];
      expect(norm(got), norm(want['wk']), reason: why);
      final food = c.food(p);
      expect(food.off, want['food']['off'], reason: why);
      if (food.off == null) {
        expect([food.kcal, food.burn, food.proteinLo, food.proteinHi],
            [want['food']['kcal'], want['food']['burn'], ...want['food']['protein']], reason: why);
      }
      final t = c.trend(ws, today);
      want['trend'] == null ? expect(t, null, reason: why) : expect(t, closeTo(want['trend'], 1e-9), reason: why);
      final n = c.next(p, ss, today);
      expect(n == null ? null : {'date': n.date, 'type': n.type}, want['next'], reason: why);
      final wk = c.week(p, ss, today);
      expect([for (final d in wk.days) [d.date, d.type, d.done.length]], want['week'], reason: why);
      expect(wk.done, want['done'], reason: why);
      expect([for (final a in c.advise(p, ss, ws, today)) {'t': a.title, 'b': a.body, 'go': ?a.go}], want['advise'],
          reason: why);
      final g = c.goalCheck(goal: p.goal, age: p.age, height: p.height, weight: p.weight, target: p.target);
      expect({'block': ?g.block, 'note': ?g.note}, want['goal'], reason: why);
    }
  });
}
