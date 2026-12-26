/* First Rep: the coaching rules. Pure functions, no DOM, covered by tests/coach.test.js */
(function (root) {
  const D = typeof module !== 'undefined' ? require('./data.js') : root.DATA;
  const EX = D.EX;

  // ---------- dates (always local) ----------
  const ymd = d => d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
  const day = s => { const [y, m, d] = s.split('-').map(Number); return new Date(y, m - 1, d, 12); };
  const diff = (a, b) => Math.round((day(b) - day(a)) / 864e5);
  const add = (s, n) => { const d = day(s); d.setDate(d.getDate() + n); return ymd(d); };
  const dow = s => (day(s).getDay() + 6) % 7; // 0 = Monday
  const monday = s => add(s, -dow(s));

  const bmi = (kg, cm) => kg / ((cm / 100) ** 2);
  const minHealthy = cm => Math.ceil(18.5 * (cm / 100) ** 2);

  // ---------- profile checks ----------
  const needsDoctor = p => !!p.health && !p.cleared;
  const isMinor = p => p.age < 18;

  /** What to say about the chosen goal before the plan is made. Returns {block?, note?}. */
  function goalCheck(p) {
    const b = bmi(p.weight, p.height);
    if (p.goal === 'lose') {
      if (isMinor(p)) return { block: 'Under 18, this app does not set weight-loss goals. Pick "Get fitter" and talk to a parent and a doctor about weight.' };
      if (b < 18.5) return { block: 'Your weight is already below the healthy range for your height, so losing more is not a safe goal. Pick another goal and talk to a doctor about your weight.' };
      if (p.target && p.target < minHealthy(p.height)) return { block: `That target is below the healthy range for your height. The lowest target you can set is ${minHealthy(p.height)} kg.` };
      if (p.target && p.target >= p.weight) return { block: 'Your target weight needs to be lower than your current weight for this goal.' };
      if (b < 22) return { note: 'You are already in the healthy range. Building muscle may change how you look and feel more than losing weight.' };
    }
    return {};
  }

  // ---------- phases ----------
  const lifts = ss => ss.filter(s => s.type !== 'cardio');
  function phase(n) {
    if (n < 6) return { id: 'learn', n: 'Learn', from: 0, to: 6, t: 'Learn the movements with light weights' };
    if (n < 24) return { id: 'build', n: 'Build', from: 6, to: 24, t: 'Three sets, and small weight jumps' };
    return { id: 'push', n: 'Push', from: 24, to: null, t: 'Training shaped fully around your goal' };
  }

  /** Session type for each chosen weekday, in week order. */
  function slots(p, ph) {
    const n = p.days.length;
    if (needsDoctor(p)) return Array(n).fill('cardio');
    if (ph.id === 'learn') return { 1: ['full'], 2: ['full', 'full'], 3: ['full', 'full', 'full'], 4: ['full', 'full', 'cardio', 'full'], 5: ['full', 'cardio', 'full', 'cardio', 'full'] }[n];
    return { 1: ['full'], 2: ['full', 'full'], 3: ['full', 'full', 'full'], 4: ['upper', 'lower', 'upper', 'lower'], 5: ['upper', 'lower', 'cardio', 'upper', 'lower'] }[n];
  }
  function typeOn(p, ph, date) {
    const i = p.days.slice().sort((a, b) => a - b).indexOf(dow(date));
    return i < 0 ? null : slots(p, ph)[i];
  }

  // ---------- exercise choice ----------
  const SLOT = {
    quad: ['legpress', 'goblet', 'stepup', 'bridge'], quad2: ['goblet', 'legpress', 'stepup', 'bridge'],
    hinge: ['rdl', 'bridge', 'legcurl'], ham: ['legcurl', 'bridge'], glute: ['bridge', 'legcurl'],
    push: ['chestpress', 'pushup'], vpush: ['shoulderpress', 'facepull'],
    hpull: ['row', 'latpull'], vpull: ['latpull', 'row'], rear: ['facepull'],
    bi: ['curl', 'facepull'], tri: ['pushdown'], core: ['deadbug', 'plank'], core2: ['plank', 'deadbug'], calf: ['calf'], bal: ['balance'],
  };
  const DAYS = {
    learn: { A: ['quad', 'push', 'hpull', 'core', 'ham', 'bi', 'calf'], B: ['vpull', 'quad', 'push', 'glute', 'core2', 'vpush', 'tri'] },
    full: { A: ['quad', 'push', 'hpull', 'hinge', 'core', 'bi', 'calf'], B: ['vpull', 'quad2', 'push', 'ham', 'core2', 'vpush', 'tri'] },
    upper: { A: ['push', 'hpull', 'vpush', 'vpull', 'tri', 'bi', 'rear'], B: ['vpull', 'push', 'hpull', 'vpush', 'bi', 'tri', 'rear'] },
    lower: { A: ['quad', 'hinge', 'core', 'ham', 'calf', 'quad2', 'glute'], B: ['quad2', 'ham', 'core2', 'glute', 'calf', 'quad', 'hinge'] },
  };
  const allowed = (p, id) => !(EX[id].avoid || []).some(l => (p.limits || []).includes(l));

  function count(p) {
    let n = p.mins <= 30 ? 4 : p.mins <= 45 ? 5 : 7;
    if (cardioMin(p) >= 10) n = Math.max(4, n - 1);
    return n;
  }
  /** Minutes of cardio after lifting. */
  function cardioMin(p) {
    const more = p.goal === 'lose' || p.goal === 'fit';
    return p.mins <= 30 ? 0 : p.mins <= 45 ? (more ? 10 : 0) : more ? 15 : 5;
  }

  function reps(p, ph, ex) {
    if (ex.reps) return ex.reps;
    if (ph.id === 'learn') return [10, 12];
    if (p.age >= 65 || p.age < 18) return [10, 12];
    if (p.goal === 'fit') return [12, 15];
    if (p.goal === 'strong' && ex.big && ex.unit === 'kg') return ph.id === 'push' ? [5, 6] : [6, 8];
    return [8, 12];
  }
  function setsFor(p, ph) {
    if (ph.id === 'learn' || p.mins <= 30) return 2;
    return 3;
  }

  /** The full workout for a session type. feel: good | tired | sore | null */
  function workout(p, sessions, type, feel, today) {
    const L = lifts(sessions), ph = phase(L.length);
    if (type === 'cardio') return { type, title: 'Easy cardio', items: [], cardio: needsDoctor(p) ? 20 : Math.min(40, Math.max(20, p.mins - 10)), warm: 3, phase: ph };
    const variant = L.filter(s => s.type === type).length % 2 ? 'B' : 'A';
    const list = DAYS[type === 'full' && ph.id === 'learn' ? 'learn' : type][variant].slice();
    if (p.age >= 65) list.splice(3, 0, 'bal');
    const ids = [];
    for (const s of list) {
      if (ids.length >= count(p)) break;
      let id = SLOT[s].find(x => allowed(p, x) && !ids.includes(x));
      const sw = id && p.swaps && p.swaps[id];
      if (sw && EX[sw] && allowed(p, sw) && !ids.includes(sw)) id = sw;
      if (id) ids.push(id);
    }
    const tired = feel === 'tired' || feel === 'sore';
    const items = ids.map(id => {
      const ex = EX[id], r = reps(p, ph, ex);
      const sets = Math.max(tired ? 1 : 2, setsFor(p, ph) - (tired ? 1 : 0));
      const rest = p.goal === 'strong' && ex.big && ph.id !== 'learn' ? 150 : ex.big ? 90 : 60;
      return { id, sets, reps: r, rest, load: load(p, sessions, id, r, today, tired) };
    });
    const title = { full: 'Full body ', upper: 'Upper body ', lower: 'Lower body ' }[type] + variant;
    const w = { type, variant, title, items, cardio: tired ? 0 : cardioMin(p), warm: 5, phase: ph };
    while (items.length > 3 && minutes(w) > p.mins + 5) items.pop(); // keep the promise on time
    return w;
  }
  function minutes(w) {
    const t = w.items.reduce((s, i) => s + i.sets * (40 + i.rest) + 60, 0) / 60;
    return Math.round((w.warm + t + (w.cardio || 0) + 3) / 5) * 5;
  }

  // ---------- weights ----------
  const round = (w, step) => Math.max(step, Math.round(w / step) * step);
  function firstWeight(p, ex) {
    let f = ex.start;
    if (p.sex === 'f') f *= .7; else if (p.sex !== 'm') f *= .82;
    if (p.age >= 60 || p.age < 18) f *= .75; else if (p.age >= 45) f *= .9;
    if (p.active === 'low') f *= .85;
    const kg = Math.min(p.weight, 25 * (p.height / 100) ** 2); // do not scale up with extra body weight
    return Math.max(ex.step, Math.floor(kg * f / ex.step) * ex.step);
  }
  const past = (sessions, id) => sessions.slice().sort((a, b) => a.at - b.at).map(s => ({ s, e: (s.ex || []).find(e => e.id === id) })).filter(x => x.e && x.e.sets && x.e.sets.length);

  /** Next target for one exercise, with the reason in plain words. */
  function load(p, sessions, id, r, today, tired) {
    const ex = EX[id], h = past(sessions, id), last = h[h.length - 1];
    if (!last) {
      if (ex.unit === 'kg') return { w: firstWeight(p, ex), r: Math.max(8, r[0]), k: 'first', why: `A light first guess. If ${Math.max(8, r[0])} reps feel heavy, go down.` };
      return { w: 0, r: r[0], k: 'first', why: ex.unit === 'sec' ? 'Stop as soon as your form slips.' : 'Your own body weight is enough.' };
    }
    const sets = last.e.sets, w = Math.max(...sets.map(s => s.w || 0)), lo = Math.min(...sets.map(s => s.r)), eff = last.e.eff;
    const prev = h[h.length - 2], gap = diff(last.s.date, today);
    if (ex.unit !== 'kg') {
      const inc = ex.unit === 'sec' ? 5 : 1;
      if (last.e.pain) return { w: 0, r: Math.max(inc, Math.round(lo * .6)), k: 'down', why: 'It hurt last time. Do less, or swap it.' };
      if (gap > 10) return { w: 0, r: r[0], k: 'down', why: `It has been ${gap} days. Ease back in.` };
      if (tired || eff === 'hard') return { w: 0, r: Math.max(inc, lo), k: 'same', why: 'Match last time, no more.' };
      const n = Math.min(r[1], lo + inc);
      return { w: 0, r: Math.max(inc, n), k: n > lo ? 'up' : 'same', why: n > lo ? 'A little more than last time.' : 'Top of the range. Slow each rep down to make it harder.' };
    }
    const at = (x, k, why) => ({ w: round(x, ex.step), r: r[0], k, why });
    if (last.e.pain) return at(w * .8, 'down', 'It hurt last time. Go much lighter, or swap it.');
    if (gap > 21) return at(w * .8, 'down', `It has been ${gap} days. Start about 20% lighter.`);
    if (gap > 10) return at(w * .9, 'down', `It has been ${gap} days. Start a bit lighter.`);
    if (tired) return at(w, 'same', 'Same weight today, one set fewer.');
    if (lo >= r[1] && eff !== 'hard') {
      const jump = eff === 'easy' && w >= ex.step * 4 ? 2 : 1;
      return { w: w + ex.step * jump, r: r[0], k: 'up', why: `You did ${lo} reps in every set. Time for more weight.` };
    }
    if (eff === 'hard' && (lo < r[0] || (prev && prev.e.eff === 'hard' && Math.max(...prev.e.sets.map(s => s.w || 0)) >= w))) {
      const d = Math.min(w - ex.step, round(w * .9, ex.step));
      return d >= ex.step ? { w: d, r: r[0], k: 'down', why: 'Last time was too hard. Lighter, with clean reps.' } : at(w, 'same', 'Lightest setting. Do fewer reps if you need to.');
    }
    return { w, r: Math.min(r[1], Math.max(r[0], lo + 1)), k: 'same', why: `Same weight. Try for ${Math.min(r[1], Math.max(r[0], lo + 1))} reps.` };
  }

  // ---------- food ----------
  /** Daily targets, or {off: reason} where numbers are not appropriate. */
  function food(p) {
    if (isMinor(p)) return { off: 'Under 18, regular meals matter more than numbers. Eat enough, and include protein in each meal.' };
    if (p.health) return { off: 'Because of your health answer, ask your doctor or a dietitian for your numbers. The meal ideas below are general.' };
    const b = bmi(p.weight, p.height);
    if (b < 18.5) return { off: 'Your weight is below the healthy range for your height. A doctor or dietitian can help you gain it safely.' };
    const base = 10 * p.weight + 6.25 * p.height - 5 * p.age, bmr = base + (p.sex === 'm' ? 5 : p.sex === 'f' ? -161 : -78);
    const burn = bmr * ({ low: 1.35, mid: 1.5, high: 1.7 }[p.active] || 1.4);
    let k = burn;
    if (p.goal === 'lose') k = Math.max(bmr, p.sex === 'm' ? 1500 : p.sex === 'f' ? 1200 : 1350, burn - Math.min(450, burn * .18));
    if (p.goal === 'muscle') k = burn + 200;
    const ref = b > 27 ? 25 * (p.height / 100) ** 2 : p.weight;
    const r5 = x => Math.round(x / 5) * 5, r50 = x => Math.round(x / 50) * 50;
    return { kcal: r50(k), burn: r50(burn), protein: [r5(ref * 1.2), r5(ref * 1.6)] };
  }

  // ---------- body-weight trend ----------
  /** Percent of body weight per week over the last 4 weeks, or null if there is not enough data. */
  function trend(ws, today) {
    const x = ws.filter(w => { const d = diff(w.date, today); return d >= 0 && d <= 28; }).map(w => [diff(w.date, today) * -1, w.kg]).sort((a, b) => a[0] - b[0]);
    if (x.length < 3 || x[x.length - 1][0] - x[0][0] < 14) return null;
    const n = x.length, mx = x.reduce((s, v) => s + v[0], 0) / n, my = x.reduce((s, v) => s + v[1], 0) / n;
    const m = x.reduce((s, v) => s + (v[0] - mx) * (v[1] - my), 0) / x.reduce((s, v) => s + (v[0] - mx) ** 2, 0);
    return m * 7 / my * 100;
  }

  // ---------- week ----------
  function week(p, sessions, today, show = today) {
    const m = monday(show), ph = phase(lifts(sessions).length);
    const days = [...Array(7)].map((_, i) => { const date = add(m, i); return { date, type: date < p.start ? null : typeOn(p, ph, date), done: sessions.filter(s => s.date === date), past: date < today, today: date === today }; });
    return { days, done: sessions.filter(s => s.date >= m && s.date <= add(m, 6)).length, goal: p.days.length };
  }
  /** Next planned training date from today on. */
  function next(p, sessions, today) {
    const ph = phase(lifts(sessions).length), from = p.start > today ? p.start : today;
    for (let i = 0; i < 8; i++) { const d = add(from, i); const t = typeOn(p, ph, d); if (t && !sessions.some(s => s.date === d)) return { date: d, type: t }; }
    return null;
  }

  // ---------- the guide's messages, most important first ----------
  function advise(p, sessions, ws, today) {
    const out = [], L = lifts(sessions), last = sessions.reduce((m, s) => !m || s.at > m.at ? s : m, null);
    const say = (t, b, go) => out.push({ t, b, go });
    if (needsDoctor(p)) say('Talk to your doctor before lifting', 'You said a health point applies to you. Until a doctor clears you, this app only plans easy walking or cycling. When you have the OK, confirm it in your profile.', 'edit');
    const pains = {}; sessions.slice(-8).forEach(s => (s.ex || []).forEach(e => { if (e.pain) pains[e.id] = (pains[e.id] || 0) + 1; }));
    const recur = Object.keys(pains).find(k => pains[k] >= 2 && !(p.swaps && p.swaps[k]));
    if (recur) say(`${EX[recur].n} keeps hurting`, 'It hurt in two sessions. Swap it for another exercise, and have a trainer or physiotherapist look at it.', 'swap:' + recur);
    if (last) {
      const g = diff(last.date, today);
      if (g > 10) say('Welcome back', `Your last workout was ${g} days ago. Your weights are set lower today, and they will come back quickly.`);
    }
    if (last && L.length === 6) say('You finished the Learn phase', 'You know the movements now. From here you do more sets and the weights start to climb.', 'tab:plan');
    if (L.length === 24) say('24 workouts done', 'Your plan now follows your goal fully. A good moment to have a trainer check your technique once.');
    const t = isMinor(p) || p.health ? null : trend(ws, today);
    if (t !== null) {
      if (t < -1) say('You are losing weight fast', 'More than 1% of your body weight a week costs muscle and energy. Eat about 200 kcal more a day.', 'learn:food');
      else if (p.goal === 'lose' && t > -.15) {
        const under = p.target && ws.length && ws[ws.length - 1].kg <= p.target;
        if (!under) say('Your weight is holding steady', 'Before eating less, check drinks, oil and snacks, and add a 20-minute walk on rest days. Your strength may still be growing.', 'learn:food');
      } else if (p.goal === 'muscle' && t < .05) say('Eat a little more to grow', 'Your weight is not going up. Add one snack with protein a day, such as curd, eggs or a handful of nuts.', 'learn:food');
      else if (p.goal === 'lose') say('Good pace', `You are losing about ${Math.abs(t).toFixed(1)}% a week. That is a rate you can keep up.`);
    }
    if (p.goal === 'lose' && p.target && ws.length && ws[ws.length - 1].kg <= p.target) say('You reached your target weight', 'Change your goal to stay strong or build muscle, so your plan and food targets move with you.', 'edit');
    if (L.length) {
      const stuck = Object.keys(EX).find(id => { const h = past(sessions, id).slice(-4); return EX[id].unit === 'kg' && h.length === 4 && new Set(h.map(x => Math.max(...x.e.sets.map(s => s.w || 0)))).size === 1 && Math.min(...h[3].e.sets.map(s => s.r)) <= Math.min(...h[0].e.sets.map(s => s.r)); });
      if (stuck) say(`${EX[stuck].n} has stalled`, 'Four sessions at the same level. Rest a full 2 minutes between sets, sleep well, or swap it for a few weeks.', 'ex:' + stuck);
    }
    const lastW = ws.length ? ws[ws.length - 1].date : null;
    if (!isMinor(p) && sessions.length && (!lastW || diff(lastW, today) >= 7)) say('Log your weight', 'Once a week, in the morning, is enough. It lets the guide adjust your food advice.', 'weigh');
    if (sessions.length && sessions.length < 6 && last && diff(last.date, today) <= 2) say('Sore muscles are normal', 'It fades after a few sessions. Walk, sleep and drink water. Sharp or joint pain is different.', 'learn:sore');
    if (p.age >= 65) say('Add balance', 'Your sessions include balance work. Try to do some on three days a week, also at home.');
    return out;
  }

  const api = { ymd, day, diff, add, dow, monday, bmi, minHealthy, needsDoctor, isMinor, goalCheck, lifts, phase, slots, typeOn, allowed, workout, minutes, load, firstWeight, past, food, trend, week, next, advise, cardioMin };
  if (typeof module !== 'undefined') module.exports = api; else root.COACH = api;
})(this);
