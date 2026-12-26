// Run with: node --test
const test = require('node:test'), assert = require('node:assert');
const C = require('../js/coach.js'), { EX } = require('../js/data.js');
const T = '2027-01-15';
const base = { name: 'Test', age: 30, sex: 'm', height: 175, weight: 80, goal: 'health', days: [0, 2, 4], mins: 60, active: 'low', limits: [], start: '2027-01-04' };
const P = o => ({ ...base, ...o });
const S = (date, ex, type = 'full') => ({ date, at: C.day(date).getTime(), type, ex });
const E = (id, w, r, eff, pain) => ({ id, sets: r.map(x => ({ w, r: x })), eff, pain });

test('every profile combination gives a valid workout', () => {
  let n = 0;
  for (const goal of ['lose', 'muscle', 'strong', 'fit', 'health']) for (const days of [[0], [0, 3], [0, 2, 4], [0, 1, 3, 4], [0, 1, 2, 4, 5]])
    for (const mins of [30, 45, 60]) for (const age of [16, 30, 70]) for (const limits of [[], ['knee'], ['back'], ['shoulder'], ['wrist'], ['knee', 'back', 'shoulder', 'wrist']])
      for (const done of [0, 6, 24]) {
        const p = P({ goal, days, mins, age, limits }), ss = [...Array(done)].map((_, i) => S(C.add('2026-11-01', i), []));
        for (const type of new Set(C.slots(p, C.phase(done)))) {
          const w = C.workout(p, ss, type, null, T); n++;
          if (type === 'cardio') { assert.ok(w.cardio >= 20); continue; }
          assert.ok(w.items.length >= 3, `${type} ${limits} ${mins} gave ${w.items.length}`);
          assert.equal(new Set(w.items.map(i => i.id)).size, w.items.length, 'duplicate exercise');
          for (const i of w.items) { assert.ok(C.allowed(p, i.id)); assert.ok(i.load.r > 0 && i.load.w >= 0); if (EX[i.id].unit === 'kg') assert.ok(i.load.w >= EX[i.id].step); }
          assert.ok(C.minutes(w) <= mins + 5 || w.items.length === 3, `${mins} min plan takes ${C.minutes(w)} (${goal} ${type} ${done})`);
        }
      }
  assert.ok(n > 1000);
});
test('weight goes up after full sets, not after hard ones', () => {
  const l = (r, eff) => C.load(P(), [S('2027-01-13', [E('legpress', 40, r, eff)])], 'legpress', [10, 12], T);
  assert.equal(l([12, 12], 'ok').w, 45); assert.equal(l([12, 12], 'easy').w, 50);
  assert.equal(l([12, 12], 'hard').w, 40); assert.equal(l([11, 10], 'ok').w, 40); assert.equal(l([11, 10], 'ok').r, 11);
  assert.equal(l([8, 7], 'hard').w, 35);
});
test('breaks, pain and tiredness lower the load', () => {
  const ss = d => [S(d, [E('legpress', 50, [12, 12], 'ok')])];
  assert.equal(C.load(P(), ss('2027-01-03'), 'legpress', [10, 12], T).w, 45);
  assert.equal(C.load(P(), ss('2026-12-10'), 'legpress', [10, 12], T).w, 40);
  assert.equal(C.load(P(), ss('2027-01-13'), 'legpress', [10, 12], T, true).w, 50);
  assert.equal(C.load(P(), [S('2027-01-13', [E('legpress', 50, [12, 12], 'ok', true)])], 'legpress', [10, 12], T).w, 40);
});
test('never suggests less than the smallest step', () => {
  const x = C.load(P(), [S('2027-01-13', [E('curl', 1, [4, 4], 'hard')])], 'curl', [10, 12], T); assert.equal(x.w, 1);
});
test('unsafe weight goals are blocked', () => {
  assert.ok(C.goalCheck(P({ goal: 'lose', weight: 50 })).block); assert.ok(C.goalCheck(P({ goal: 'lose', target: 50 })).block);
  assert.ok(C.goalCheck(P({ goal: 'lose', age: 16 })).block); assert.ok(!C.goalCheck(P({ goal: 'lose', target: 74 })).block);
});
test('no food numbers for minors, health flag or low weight; never under resting need', () => {
  assert.ok(C.food(P({ age: 16 })).off); assert.ok(C.food(P({ health: true })).off); assert.ok(C.food(P({ weight: 50 })).off);
  const f = C.food(P({ goal: 'lose' })); assert.ok(f.kcal >= 1700 && f.kcal < f.burn);
  const s = C.food(P({ goal: 'lose', sex: 'f', height: 150, weight: 48, age: 60 })); assert.ok(s.kcal >= 1200, s.kcal);
});
test('trend needs two weeks and three entries', () => {
  assert.equal(C.trend([{ date: '2027-01-10', kg: 80 }, { date: T, kg: 79 }], T), null);
  const t = C.trend([{ date: '2027-01-01', kg: 80 }, { date: '2027-01-08', kg: 79.5 }, { date: T, kg: 79 }], T); assert.ok(t < -.5 && t > -.8);
});
test('fast loss and doctor messages appear', () => {
  const ws = [{ date: '2027-01-01', kg: 80 }, { date: '2027-01-08', kg: 78.5 }, { date: T, kg: 77 }];
  assert.ok(C.advise(P({ goal: 'lose' }), [S('2027-01-13', [])], ws, T).some(a => /fast/.test(a.t)));
  assert.match(C.advise(P({ health: true }), [], [], T)[0].t, /doctor/);
  assert.ok(!C.advise(P({ health: true, cleared: true }), [], [], T).some(a => /doctor/.test(a.t)));
});
test('next session and week', () => {
  assert.deepEqual(C.next(P(), [], T), { date: T, type: 'full' });
  assert.equal(C.next(P({ start: '2027-02-02' }), [], T).date, '2027-02-03');
  assert.equal(C.week(P(), [S('2027-01-13', [])], T).done, 1);
});
