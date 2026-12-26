/* First Rep: screens and taps. */
{
const D = DATA, C = COACH, S = STORE, P = PWA, EX = D.EX;
const $ = s => document.querySelector(s);
const esc = v => String(v ?? '').replace(/[&<>"']/g, c => '&#' + c.charCodeAt(0) + ';');
const num = (v, d = 0) => Number.isFinite(+v) ? +v : d;
const kg = n => String(Math.round(n * 10) / 10);
const today = () => C.ymd(new Date());
const DAY = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const nice = d => C.day(d).toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' });
const short = d => C.day(d).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' });
const when = d => { const n = C.diff(today(), d); return n === 0 ? 'today' : n === 1 ? 'tomorrow' : n > 1 && n < 7 ? 'on ' + C.day(d).toLocaleDateString('en-GB', { weekday: 'long' }) : 'on ' + short(d); };
const plural = (n, w) => `${n} ${w}${n === 1 ? '' : 's'}`;
const GOALS = { lose: ['Lose fat', 'Slow, steady loss while you keep your muscle'], muscle: ['Build muscle', 'Look and feel stronger'], strong: ['Get stronger', 'Lift heavier over time'], fit: ['Get fitter', 'More stamina, less out of breath'], health: ['Feel healthy', 'Move well, sleep better, less back trouble'] };
const LIMITS = { knee: 'Knees', back: 'Lower back', shoulder: 'Shoulders', wrist: 'Wrists' };
const TYPE = { full: 'Full body', upper: 'Upper body', lower: 'Lower body', cardio: 'Easy cardio' };
const I = {
  check: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 13l5 5L19 7"/></svg>', x: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 5l14 14M19 5L5 19"/></svg>',
  today: '<path d="M2 12h3M19 12h3M9 12h6M5.5 7v10M8.5 4.5v15M15.5 4.5v15M18.5 7v10"/>', plan: '<path d="M4 6h16v14H4zM4 10h16M8 3v4M16 3v4"/>', kit: '<path d="M4 9h16l-1 11H5zM8 9V7a4 4 0 0 1 8 0v2"/>',
  learn: '<path d="M12 6c-2-1.6-5-2-8-2v14c3 0 6 .4 8 2 2-1.6 5-2 8-2V4c-3 0-6 .4-8 2zM12 6v14"/>', me: '<circle cx="12" cy="8" r="4"/><path d="M4 21c.6-4.4 3.8-7 8-7s7.400 2.600 8 7"/>',
};

// ---------- reading saved data (never trust its types) ----------
const pick = (v, o, d) => Object.hasOwn(o, v) ? v : d;
function cleanP(r) {
  const days = [...new Set((Array.isArray(r.days) ? r.days : []).map(Number))].filter(d => d >= 0 && d <= 6).sort().slice(0, 5), obj = o => o && typeof o === 'object' ? o : {};
  return { id: r.key.slice(2), name: String(r.name || 'Me').slice(0, 24), age: num(r.age, 30), sex: ['m', 'f'].includes(r.sex) ? r.sex : 'x', height: num(r.height, 170), weight: num(r.weight, 70), target: num(r.target) || null,
    goal: pick(r.goal, GOALS, 'health'), active: ['low', 'mid', 'high'].includes(r.active) ? r.active : 'low', days: days.length ? days : [0, 3], mins: num(r.mins, 45), start: /^\d{4}-\d\d-\d\d$/.test(r.start) ? r.start : today(),
    limits: (Array.isArray(r.limits) ? r.limits : []).filter(l => LIMITS[l]), health: !!r.health, cleared: !!r.cleared, diet: ['all', 'egg', 'veg', 'vegan'].includes(r.diet) ? r.diet : 'all', cuisine: ['indian', 'europe', 'both'].includes(r.cuisine) ? r.cuisine : 'both',
    ticks: obj(r.ticks), kit: obj(r.kit), swaps: Object.fromEntries(Object.entries(obj(r.swaps)).filter(([a, b]) => EX[a] && EX[b])) };
}
const cleanS = r => ({ key: r.key, date: /^\d{4}-\d\d-\d\d$/.test(r.date) ? r.date : '2000-01-01', at: num(r.at), type: pick(r.type, TYPE, 'full'), title: String(r.title || ''), mins: num(r.mins), cardio: num(r.cardio),
  ex: (Array.isArray(r.ex) ? r.ex : []).filter(e => e && Object.hasOwn(EX, e.id)).map(e => ({ id: e.id, eff: ['easy', 'ok', 'hard'].includes(e.eff) ? e.eff : null, pain: !!e.pain, sets: (Array.isArray(e.sets) ? e.sets : []).map(s => ({ w: num(s.w), r: num(s.r) })) })) });
const profiles = () => S.list('p_').map(cleanP);
let me, sess, ws;
function load() {
  const all = profiles(); me = all.find(p => p.id === S.dev.active) || all[0] || null;
  if (!me) { sess = []; ws = []; return; }
  sess = S.list(`s_${me.id}_`).map(cleanS).sort((a, b) => a.at - b.at);
  ws = S.list(`w_${me.id}_`).map(r => ({ key: r.key, date: r.key.split('_')[2], kg: num(r.kg) })).filter(w => /^\d{4}-\d\d-\d\d$/.test(w.date) && w.kg > 0).sort((a, b) => a.date < b.date ? -1 : 1);
  if (ws.length) me.weight = ws[ws.length - 1].kg;
}
function saveP(ch) { const { id, ...r } = { ...me, ...ch }; S.put('p_' + id, r); load(); }

// ---------- view state ----------
const ui = { tab: 'today', layer: null, sheet: null };
let draft = null, timer = null;

// ---------- small pieces ----------
const btn = (a, t, c = '') => `<button class="btn ${c}" data-a="${a}">${t}</button>`;
const link = (a, t) => `<button class="link" data-a="${a}">${t}</button>`;
const tickRow = (a, on, t, sub, end = '') => `<li><button class="row" role="checkbox" aria-checked="${!!on}" data-a="${a}"><span class="tick">${I.check}</span><span><b>${t}</b>${sub ? `<span class="soft small">${sub}</span>` : ''}</span>${end ? `<span class="end small">${end}</span>` : ''}</button></li>`;
const goRow = (a, t, sub, lead = '', end = '') => `<li><button class="row" data-a="${a}">${lead}<span><b>${t}</b>${sub ? `<span class="soft small">${sub}</span>` : ''}</span>${end ? `<span class="end small">${end}</span>` : ''}</button></li>`;
const chip = (a, on, t, sub) => `<button class="chip" role="${/^set:/.test(a) ? 'radio' : 'checkbox'}" aria-checked="${!!on}" data-a="${a}">${t}${sub ? `<small>${sub}</small>` : ''}</button>`;
const thumb = id => `<span class="thumb">${FIG.svg(id, .6, false)}</span>`;
const unit = (ex, w) => `${kg(w)} kg${ex.per ? ' ' + ex.per : ''}`;
const repText = (ex, r) => `${r[0]} to ${r[1]} ${ex.unit === 'sec' ? 'seconds' : 'reps'}${ex.per2 ? ', ' + ex.per2 : ''}`;
const top = right => `<div class="top"><button class="who" data-a="sheet:people" aria-label="Switch profile"><span class="disc"><b>${esc(me.name.trim()[0] || 'M').toUpperCase()}</b></span>${esc(me.name)}</button><span>${right}</span></div>`;

/** The bar loads one pair of plates for each workout done this week. */
function barbell(done, goal, field) {
  const cols = ['#d6281f', '#ffc400', '#fff', '#176b43', '#1746a2'].filter(c => c !== { train: '#1746a2', prep: '#ffc400', rest: '#176b43' }[field]);
  const n = Math.max(goal, Math.min(done, 6)), H = [104, 96, 84, 72, 60, 50]; let out = '';
  for (let i = 0; i < n; i++) {
    const h = H[i], y = 60 - h / 2, on = i < done;
    for (const s of [-1, 1]) {
      const x = 196.5 + s * (84 + i * 18) - 7.5;
      out += on ? `<rect class="pl" style="--from:${s * 120}px;animation-delay:${i * .07}s" x="${x}" y="${y}" width="15" height="${h}" rx="4" fill="${cols[i % cols.length]}"/>`
        : `<rect x="${x + 1}" y="${y + 1}" width="13" height="${h - 2}" rx="4" fill="none" stroke="currentColor" stroke-width="2" stroke-dasharray="4 4" opacity=".7"/>`;
    }
  }
  return `<svg class="bar" viewBox="0 0 393 120" role="img" aria-label="${done} of ${goal} workouts done this week"><rect x="0" y="56" width="393" height="8" fill="#0f0f0f"/><rect x="118" y="53" width="8" height="14" fill="#0f0f0f"/><rect x="267" y="53" width="8" height="14" fill="#0f0f0f"/>${out}</svg>`;
}
const noteHTML = a => `<div class="note ${/doctor|hurting|fast/.test(a.t) ? 'warn' : ''}"><h3>${a.t}</h3><p>${a.b}</p>${a.go ? link(goAct(a.go), { edit: 'Open my profile', swap: 'Swap it', learn: 'Read more', weigh: 'Log weight', ex: 'See the exercise', tab: 'See my plan' }[a.go.split(':')[0]]) : ''}</div>`;
const goAct = g => { const [k, v] = g.split(':'); return { edit: 'edit', swap: 'sheet:swap:' + v, learn: 'learn:' + v, weigh: 'sheet:weigh', ex: 'ex:' + v, tab: 'tab:' + v }[k]; };

// ---------- Today ----------
function prepList(groups) {
  return groups.map(g => `<h2>${g.t}</h2><ul class="rows">${g.items.filter(i => i[2] !== 'health' || me.health).map(i => tickRow('tick:' + i[0], me.ticks[i[0]], i[1])).join('')}</ul>`).join('');
}
function vToday() {
  const t = today(), w = C.week(me, sess, t), nx = C.next(me, sess, t), doneToday = sess.filter(s => s.date === t), live = S.live && S.live.pid === me.id;
  const tips = C.advise(me, sess, ws, t);
  let cls, head, sub, act = '', body = '';
  if (live) { cls = ''; head = 'Workout in progress'; sub = 'Your sets are saved. Pick up where you stopped.'; act = btn('resume', 'Continue workout'); }
  else if (!sess.length) {
    const left = C.diff(t, me.start), all = D.PREP.flatMap(g => g.items).filter(i => i[2] !== 'health' || me.health), ok = all.filter(i => me.ticks[i[0]]).length;
    cls = 'prep';
    if (left > 0) { head = left === 1 ? 'Your first visit is tomorrow' : `${left} days until your first visit`; sub = `${ok} of ${all.length} things ready. Tick them off and day one will feel easy.`; act = btn('dayone:0', 'See how day one goes'); }
    else { cls = ''; head = 'Day one'; sub = 'Read the short walk-through first. Then start your workout and the app takes you through each exercise.'; act = btn('dayone:0', 'Start the day-one guide') + btn('start', 'Go straight to the workout', 'line'); }
    body = prepList(left > 1 ? D.PREP : left === 1 ? [...D.PREP.slice(1), D.PREP[0]] : [D.PREP[2], D.PREP[0]]);
  } else if (doneToday.length) { cls = 'rest'; head = 'Done for today'; sub = nx ? `Next up: ${TYPE[nx.type].toLowerCase()} ${when(nx.date)}. Eat, drink and sleep well.` : 'Eat, drink and sleep well.'; }
  else if (nx && nx.date === t) { const k = C.workout(me, sess, nx.type, null, t); cls = ''; head = k.title; sub = k.type === 'cardio' ? `${k.cardio} minutes at a pace where you can still talk.` : `${plural(k.items.length, 'exercise')}, about ${C.minutes(k)} minutes.`; act = btn('start', 'Start workout'); body = k.items.length ? `<h2>In this workout</h2>${exList(k)}` : ''; }
  else { cls = 'rest'; head = 'Rest day'; sub = nx ? `Your muscles grow today. Next: ${TYPE[nx.type].toLowerCase()} ${when(nx.date)}.` : 'Your muscles grow today.'; act = btn('start', 'Train anyway', 'line'); body = `<h2>Good for a rest day</h2><ul class="rows">${[['walk', 'Walk for 20 to 30 minutes', 'It helps sore muscles recover'], ['protein', 'Protein in every meal', 'Dal, curd, eggs, fish, tofu or chicken'], ['sleep', 'In bed on time', 'Aim for 7 hours or more']].map(r => tickRow(`tick:${t}-${r[0]}`, me.ticks[t + '-' + r[0]], r[1], r[2])).join('')}</ul>`; }
  const f = cls === '' ? 'train' : cls;
  return `<section class="field ${cls}">${top(sess.length ? `${w.done} of ${w.goal} this week` : '')}<h1>${head}</h1>${barbell(w.done, w.goal, f)}<p>${sub}</p>${act}</section>
    ${tips.length ? `<h2>Your guide says</h2>${tips.slice(0, 3).map(noteHTML).join('')}` : ''}${body}`;
}
const exList = w => `<ul class="rows">${w.items.map(i => { const e = EX[i.id]; return goRow('ex:' + i.id, e.n, `${i.sets} sets of ${repText(e, i.reps)}`, thumb(i.id), e.unit === 'kg' ? kg(i.load.w) + ' kg' : ''); }).join('')}${w.cardio ? goRow('cardio', `${w.cardio} minutes of cardio`, 'Walk, bike or cross trainer', thumb('walk')) : ''}</ul>`;

// ---------- Plan ----------
function vPlan() {
  const t = today(), nx = C.next(me, sess, t), later = !sess.length && nx && C.monday(nx.date) > t, w = C.week(me, sess, t, later ? nx.date : t), n = C.lifts(sess).length, ph = C.phase(n), sel = ui.day && w.days.find(d => d.date === ui.day) || w.days.find(d => d.type && !d.done.length && d.date >= t) || w.days.find(d => d.today);
  const k = sel.type ? C.workout(me, sess, sel.type, null, t) : null;
  const phases = [['Learn', 0, 'Workouts 1 to 6. Two sets, light weights, whole body. You learn the machines.'], ['Build', 6, `Workouts 7 to 24. ${me.mins <= 30 ? 'Two' : 'Three'} sets, and the weight goes up when you hit all your reps.`], ['Push', 24, 'After workout 24. Sets and reps follow your goal: ' + GOALS[me.goal][0].toLowerCase() + '.']];
  return `<section class="field plain">${top('')}<h1>${later ? 'Your first week' : 'Your week'}</h1></section>
    <div class="week">${w.days.map((d, i) => `<button class="${d === sel ? 'now' : ''}" data-a="day:${d.date}" aria-label="${nice(d.date)}, ${d.done.length ? 'done' : d.type ? TYPE[d.type] : 'rest'}">${DAY[i]}<i class="${d.done.length ? 'done' : d.type || ''}">${d.done.length ? '&#10003;' : +d.date.slice(8)}</i></button>`).join('')}</div>
    <h2>${sel.done.length ? 'Done on ' + C.day(sel.date).toLocaleDateString('en-GB', { weekday: 'long' }) : k ? k.title : 'Rest day'}</h2>
    ${sel.done.length ? `<ul class="rows">${sel.done.map(sesRow).join('')}</ul>` : k ? `<p class="soft">About ${C.minutes(k)} minutes with warm-up. Weights are your next suggestion.</p><div style="height:10px"></div>${k.items.length ? exList(k) : `<ul class="rows">${goRow('cardio', `${k.cardio} minutes, easy`, 'Pick a machine. You should be able to talk', thumb('bike'))}</ul>`}` : '<p class="soft">Rest is part of the plan. A walk is always fine.</p>'}
    <h2>How your plan grows</h2><ol class="steps">${phases.map((p, i) => `<li class="${p[0] === ph.n ? 'on' : ''}"><span class="disc"><b>${i + 1}</b></span><div><h3>${p[0]}${p[0] === ph.n ? ', you are here' : ''}</h3><p class="soft">${p[2]}</p>${p[0] === ph.n && ph.to ? `<div class="prog"><i style="width:${(n - ph.from) / (ph.to - ph.from) * 100}%"></i></div><p class="small soft">${plural(ph.to - n, 'workout')} to go</p>` : ''}</div></li>`).join('')}</ol>
    <div class="note"><h3>Missed a day?</h3><p>Do the next workout when you can. The plan counts workouts, not dates, so you never fall behind.</p>${link('edit', 'Change my training days')}</div>`;
}
const sesRow = s => goRow('ses:' + s.key, esc(s.title) || TYPE[s.type], `${short(s.date)}${s.mins ? ', ' + plural(s.mins, 'minute') : ''}`, '', s.ex.length ? plural(s.ex.length, 'exercise') : '');

// ---------- Kit ----------
function vKit() {
  const its = D.KIT.filter(k => !k.if || k.if === me.sex || me.sex === 'x'), need = its.filter(k => k.tier === 'need'), left = need.filter(k => !me.kit[k.id]);
  const lo = left.reduce((s, k) => s + k.eur[0], 0), hi = left.reduce((s, k) => s + k.eur[1], 0);
  const row = k => tickRow('kit:' + k.id, me.kit[k.id], k.n, k.why, k.eur ? (k.eur[0] ? `€${k.eur[0]} to ${k.eur[1]}` : `up to €${k.eur[1]}`) : '');
  return `<section class="field prep">${top(`${need.length - left.length} of ${need.length} ready`)}<h1>${left.length ? `Still to buy: about €${lo} to €${hi}` : 'Your bag is ready'}</h1><p>${left.length ? 'Tick what you already own. Most people have half of this at home.' : 'You have everything you need for day one.'}</p></section>
    <h2>You need these</h2><ul class="rows">${need.map(row).join('')}</ul>
    <h2>Maybe later</h2><p class="soft">Wait at least a month.</p><div style="height:8px"></div><ul class="rows">${its.filter(k => k.tier === 'later').map(row).join('')}</ul>
    <h2>Save your money</h2><ul class="rows">${its.filter(k => k.tier === 'skip').map(k => `<li><div class="row"><span><b>${k.n}</b><span class="soft small">${k.why}</span></span></div></li>`).join('')}</ul>
    <h2>Before you sign with a gym, ask</h2><ul class="rows">${D.ASK.map((q, i) => tickRow('tick:ask' + i, me.ticks['ask' + i], q)).join('')}</ul>
    <p class="small soft" style="margin-top:16px">Prices are rough estimates for shops in Germany, not live prices.</p>`;
}

// ---------- Learn ----------
function vLearn() {
  return `<section class="field plain">${top('')}<h1>Learn</h1></section>
    <ul class="rows" style="margin-top:16px">${goRow('dayone:0', 'Your first day, step by step', 'From the front desk to the shower')}${goRow('learn:food', 'Food and drink', 'What to eat for your goal')}${D.LEARN.map(l => goRow('learn:' + l.id, l.t, l.d)).join('')}</ul>
    <h2>Every exercise</h2><ul class="rows">${Object.entries(EX).map(([id, e]) => goRow('ex:' + id, e.n, `${e.works}. German: ${e.de}`, thumb(id))).join('')}</ul>
    <h2>Where the advice comes from</h2><p class="soft">Training frequency and sets follow these public guidelines. First weights are the app's own cautious guess. This app does not replace a doctor or a trainer.</p>
    ${D.SOURCES.map(s => `<p style="margin-top:8px"><a href="${s[1]}" target="_blank" rel="noopener">${s[0]}</a></p>`).join('')}`;
}
function foodPage() {
  const f = C.food(me), cs = me.cuisine === 'both' ? ['indian', 'europe'] : [me.cuisine];
  const extra = { all: ['meat', 'egg', 'veg'], egg: ['egg', 'veg'], veg: ['veg'], vegan: ['vegan'] }[me.diet];
  const meals = cs.flatMap(c => [...extra.flatMap(e => D.FOOD[c][e]), ...D.FOOD[c].all]);
  return `${f.off ? `<div class="note"><h3>No numbers for you here</h3><p>${f.off}</p></div>` : `<div class="nums" style="grid-template-columns:1fr 1fr"><div><b>${f.protein[0]} to ${f.protein[1]} g</b><span class="soft">protein a day</span></div><div><b>about ${f.kcal}</b><span class="soft">kcal a day</span></div></div>
    <p class="soft" style="margin-top:12px">${{ lose: `You use roughly ${f.burn} kcal a day. A small gap is enough. Never go below your number to speed things up.`, muscle: `You use roughly ${f.burn} kcal a day. A small extra helps you grow.` }[me.goal] || 'This keeps your weight about where it is.'} These are estimates from your profile. Your weekly weight shows if they fit.</p>`}
    <h2>Easy meals with protein</h2><ul class="rows">${meals.map(m => `<li class="row">${m}</li>`).join('')}</ul>
    <h2>Around your workout</h2><ul class="rows"><li class="row"><span><b>Before</b><span class="soft small">A normal meal 2 to 3 hours before, or a banana 45 minutes before.</span></span></li><li class="row"><span><b>During</b><span class="soft small">Water is enough. Sip between sets.</span></span></li><li class="row"><span><b>After</b><span class="soft small">Your next normal meal with protein, within a few hours. No rush.</span></span></li></ul>
    <h2>Drinks</h2><p class="soft">Tea and coffee count as fluid. Sugar and full-fat milk in them add up, so if you want to lose fat, halve the sugar first.</p>`;
}

// ---------- Me ----------
function vMe() {
  const n = sess.length, first = ws[0], last = ws[ws.length - 1], best = Object.keys(EX).filter(id => EX[id].unit === 'kg').map(id => { const h = C.past(sess, id); return h.length ? [id, Math.max(...h[0].e.sets.map(s => s.w)), Math.max(...h.flatMap(x => x.e.sets.map(s => s.w)))] : null; }).filter(Boolean);
  const mins = sess.reduce((s, x) => s + x.mins, 0);
  return `<section class="field plain">${top('')}<h1>${esc(me.name)}</h1><p class="soft">${GOALS[me.goal][0]}${me.goal === 'lose' && me.target ? ` to ${kg(me.target)} kg` : ''}, ${me.days.map(d => DAY[d]).join(', ')}</p></section>
    <div class="nums"><div><b>${n}</b><span class="soft">workout${n === 1 ? '' : 's'}</span></div><div><b>${mins < 600 ? mins : Math.round(mins / 60)}</b><span class="soft">${mins < 600 ? (mins === 1 ? 'minute' : 'minutes') : 'hours'}</span></div><div><b>${kg(me.weight)}</b><span class="soft">kg now</span></div></div>
    <div style="height:18px"></div>${btn('edit', 'Edit my data and goal', 'line')}
    <h2>Body weight</h2>${ws.length > 1 ? `<svg class="chart" id="wchart" role="img" aria-label="Body weight from ${kg(first.kg)} to ${kg(last.kg)} kilograms"></svg>` : '<p class="soft">Log your weight once a week. After two entries you see a line here, and after two weeks the guide uses it.</p>'}<div style="height:12px"></div>${btn('sheet:weigh', 'Log weight')}
    <h2>Your weights</h2>${best.length ? `<ul class="rows">${best.map(b => goRow('ex:' + b[0], EX[b[0]].n, b[2] > b[1] ? `Up from ${kg(b[1])} kg` : 'First weight', '', `<b>${kg(b[2])} kg</b>`)).join('')}</ul>` : '<p class="soft">After your first workout, your best weight for each machine shows here.</p>'}
    ${n ? `<h2>Past workouts</h2><ul class="rows">${sess.slice(ui.more ? 0 : -6).reverse().map(sesRow).join('')}</ul>${n > 6 && !ui.more ? link('more', `Show all ${n}`) : ''}` : ''}
    <h2>People and backup</h2><ul class="rows">${P.offer ? goRow('sheet:install', 'Add to home screen', 'Opens like an app, also without internet') : ''}${goRow('sheet:people', 'Switch or add a person', plural(profiles().length, 'profile'))}${goRow('sheet:backup', 'Backup', S.synced ? 'Saved to your private Claude storage and this phone' : 'Saved on this phone only')}${goRow('sheet:delp', 'Delete this profile', 'Removes the plan, workouts and weights')}</ul>`;
}
function drawChart() {
  const el = $('#wchart'); if (!el) return;
  const W = el.clientWidth, H = 180, x = ws.slice(-40), v = x.map(w => w.kg), tg = me.goal === 'lose' && me.target ? me.target : null;
  const lo = Math.floor(Math.min(...v, tg ?? 1e9) - 1), hi = Math.ceil(Math.max(...v) + 1), span = C.diff(x[0].date, x[x.length - 1].date) || 1;
  const X = d => 34 + C.diff(x[0].date, d) / span * (W - 46), Y = k => 12 + (hi - k) / (hi - lo) * (H - 40), li = 'stroke="var(--line)" stroke-width="1"';
  el.innerHTML = [hi, (hi + lo) / 2, lo].map(k => `<path ${li} d="M34 ${Y(k)}H${W}"/><text x="0" y="${Y(k) + 4}">${kg(k)}</text>`).join('') + (tg ? `<path stroke="var(--good)" stroke-width="2" stroke-dasharray="5 5" d="M34 ${Y(tg)}H${W}"/><text x="${W}" y="${Y(tg) - 6}" text-anchor="end" style="fill:var(--good)">Target</text>` : '')
    + `<path fill="none" stroke="var(--act)" stroke-width="3" stroke-linejoin="round" stroke-linecap="round" d="M${x.map(w => X(w.date).toFixed(1) + ' ' + Y(w.kg).toFixed(1)).join('L')}"/><circle cx="${X(x[x.length - 1].date)}" cy="${Y(v[v.length - 1])}" r="5" fill="var(--act)"/><text x="34" y="${H - 4}">${short(x[0].date)}</text><text x="${W}" y="${H - 4}" text-anchor="end">${short(x[x.length - 1].date)}</text>`;
}

// ---------- profile form ----------
const STEPS = 5;
const newDraft = () => ({ step: 0, d: { name: '', age: '', sex: '', height: '', weight: '', target: '', goal: '', active: '', days: [], mins: 45, start: C.add(today(), 3), limits: [], health: null, diet: 'all', cuisine: 'both' } });
const input = (k, label, u, mode = 'decimal', ph = '') => `<div class="q"><label for="f-${k}">${label}</label><div class="unit"><input class="in" id="f-${k}" data-f="${k}" inputmode="${mode}" autocomplete="off" value="${esc(draft.d[k] ?? '')}" placeholder="${ph}">${u ? `<span>${u}</span>` : ''}</div></div>`;
const radio = (k, o, full) => `<div class="chips ${full ? 'full' : ''}" role="radiogroup">${o.map(([v, t, s]) => chip(`set:${k}:${v}`, String(draft.d[k]) === String(v), t, s)).join('')}</div>`;
function vForm() {
  const d = draft.d, s = draft.step, pre = draft.id ? '' : 0;
  const body = [
    () => `<h1>${draft.id ? 'About you' : 'Who is starting?'}</h1>${input('name', 'First name', '', 'text')}<div class="two">${input('age', 'Age', 'years', 'numeric')}${input('height', 'Height', 'cm', 'decimal')}</div>${input('weight', 'Weight now', 'kg')}
      <div class="q"><h3>Sex</h3><p class="hint soft small">Used only to estimate first weights and food needs.</p>${radio('sex', [['f', 'Female'], ['m', 'Male'], ['x', 'Prefer not to say']])}</div>`,
    () => `<h1>What do you want most?</h1><div class="q">${radio('goal', Object.entries(GOALS).map(([k, v]) => [k, v[0], v[1]]), 1)}</div>${d.goal === 'lose' ? input('target', 'Target weight (optional)', 'kg') : ''}`,
    () => `<h1>Your week</h1><div class="q"><h3>Which days can you train?</h3><p class="hint soft small">Two or three is a great start. Leave at least two days free.</p><div class="chips days">${DAY.map((n, i) => chip('wd:' + i, d.days.includes(i), n)).join('')}</div></div>
      <div class="q"><h3>How long per visit?</h3><p class="hint soft small">Without changing and showering.</p>${radio('mins', [[30, '30 min'], [45, '45 min'], [60, '60 min']])}</div>
      <div class="q"><label for="f-start">First visit</label><input class="in" type="date" id="f-start" data-f="start" value="${esc(d.start)}"></div>
      <div class="q"><h3>How active are you today?</h3>${radio('active', [['low', 'Mostly sitting'], ['mid', 'On my feet a bit'], ['high', 'Active most days']])}</div>`,
    () => `<h1>Your body</h1><div class="q"><h3>Any spot that hurts easily?</h3><p class="hint soft small">The plan avoids exercises that load it most.</p><div class="chips">${Object.entries(LIMITS).map(([k, v]) => chip('lim:' + k, d.limits.includes(k), v)).join('')}</div></div>
      <div class="q"><h3>Does any of this apply to you?</h3><ul class="small" style="list-style:disc;padding-left:20px;margin-bottom:12px"><li>A heart condition, high blood pressure or diabetes</li><li>Chest pain, at rest or when active</li><li>Fainting or dizziness in the last year</li><li>Another long-term condition, or medicine for one</li><li>Pregnant, or gave birth in the last 6 months</li><li>Recent surgery or an injury</li><li>A doctor told you to exercise only under supervision</li></ul>${radio('health', [['false', 'No, none'], ['true', 'Yes, at least one']])}</div>
      ${String(d.health) === 'true' ? `<div class="note warn"><h3>Check with your doctor first</h3><p>Until then the app plans easy walking and cycling only. It never asks which point applies.</p></div><ul class="rows" style="margin-top:12px">${tickRow('clr', d.cleared, 'My doctor said I can lift weights')}</ul>` : ''}`,
    () => `<h1>Food you like</h1><div class="q"><h3>What do you eat?</h3>${radio('diet', [['all', 'Everything'], ['egg', 'Vegetarian with eggs'], ['veg', 'Vegetarian'], ['vegan', 'Vegan']])}</div><div class="q"><h3>Meal ideas from</h3>${radio('cuisine', [['indian', 'Indian'], ['europe', 'European'], ['both', 'Both']])}</div>`,
  ][s]();
  return `<div class="layer"><div><div class="lhead"><div class="meter" role="img" aria-label="Step ${s + 1} of ${STEPS}">${[...Array(STEPS)].map((_, i) => `<i class="${i <= s ? 'on' : ''}"></i>`).join('')}</div>${profiles().length || draft.id ? `<button class="x" data-a="closeform" aria-label="Close">${I.x}</button>` : ''}</div>
    <div style="padding:14px 0 24px">${body}${draft.err ? `<p class="err" role="alert">${draft.err}</p>` : ''}${draft.note && s === 1 ? `<div class="note"><p>${draft.note}</p></div>` : ''}</div>
    <div class="foot"><div class="${s ? 'pair' : ''}">${s ? btn('back', 'Back', 'line') : ''}${btn('next', s < STEPS - 1 ? 'Continue' : draft.id ? 'Save changes' : 'Make my plan')}</div></div></div></div>`;
}
const val = v => parseFloat(String(v).replace(',', '.'));
function checkStep() {
  const d = draft.d, s = draft.step;
  if (s === 0) {
    if (!d.name.trim()) return 'Enter a first name.';
    if (!(val(d.age) >= 14 && val(d.age) <= 100)) return 'Enter an age from 14 to 100. Younger people should train with a coach.';
    if (!(val(d.height) >= 120 && val(d.height) <= 230)) return 'Enter your height in cm, from 120 to 230.';
    if (!(val(d.weight) >= 30 && val(d.weight) <= 300)) return 'Enter your weight in kg, from 30 to 300.';
    if (!d.sex) return 'Pick one option for sex. "Prefer not to say" is fine.';
  }
  if (s === 1) {
    if (!d.goal) return 'Pick one goal. You can change it at any time.';
    if (d.goal === 'lose' && d.target !== '' && d.target != null && !(val(d.target) > 0)) return 'Enter the target weight in kg, or leave it empty.';
    const g = C.goalCheck({ goal: d.goal, age: val(d.age), height: val(d.height), weight: val(d.weight), target: val(d.target) || null });
    if (g.block) return g.block;
    if (g.note && !draft.noted) { draft.noted = true; draft.note = g.note + ' Tap Continue to keep this goal.'; return ' '; }
  }
  if (s === 2) {
    if (!d.days.length) return 'Pick at least one training day.';
    if (d.days.length > 5) return 'Pick five days at most. Your muscles need rest to grow.';
    if (!/^\d{4}-\d\d-\d\d$/.test(d.start)) return 'Pick the date of your first visit.';
    if (!d.active) return 'Pick how active you are today.';
  }
  if (s === 3 && d.health === null) return 'Answer the health question, so the plan is safe for you.';
  return null;
}
function saveForm() {
  const d = draft.d, isNew = !draft.id, id = draft.id || Date.now().toString(36), old = S.get('p_' + id) || {}, health = String(d.health) === 'true', w = val(d.weight);
  const { key, u, ...keep } = old;
  S.put('p_' + id, { ticks: {}, kit: {}, swaps: {}, ...keep, name: d.name.trim().slice(0, 24), age: Math.round(val(d.age)), sex: d.sex, height: val(d.height), weight: w, target: d.goal === 'lose' ? val(d.target) || null : null, goal: d.goal, active: d.active, days: d.days.slice().sort(), mins: +d.mins, start: d.start, limits: d.limits, health, cleared: health && !!d.cleared, diet: d.diet, cuisine: d.cuisine });
  if (isNew || w !== draft.w0) S.put(`w_${id}_${today()}`, { kg: w });
  S.setDev({ active: id, draft: null }); draft = null; load(); ui.tab = isNew ? 'today' : ui.tab; ui.day = null;
  if (isNew) ui.layer = { k: 'ready' };
}
function vReady() {
  const f = C.food(me), nx = C.next(me, [], today()), k = C.workout(me, [], C.slots(me, C.phase(0))[0], null, today());
  return `<div class="layer"><div><div class="field" style="padding-bottom:18px;margin-top:calc(-10px - var(--st))"><h1>${esc(me.name)}, here is your plan</h1>${barbell(0, me.days.length, 'train')}<p>${C.needsDoctor(me) ? 'Easy walking or cycling until your doctor clears you to lift.' : `${plural(me.days.length, 'visit')} a week, about ${C.minutes(k)} minutes each.`}</p></div>
    <h2>What happens next</h2><ol class="steps"><li><span class="disc"><b>1</b></span><div><h3>Get ready</h3><p class="soft">Tick off the Today list and the Kit list before ${nx ? nice(nx.date) : 'your first visit'}.</p></div></li><li><span class="disc"><b>2</b></span><div><h3>Day one</h3><p class="soft">A guide from the front desk to the shower, then ${k.items.length ? plural(k.items.length, 'exercise') : 'one easy cardio session'} with moving pictures.</p></div></li><li><span class="disc"><b>3</b></span><div><h3>Log and grow</h3><p class="soft">Enter what you lifted and how it felt. The app sets your next weights.</p></div></li></ol>
    ${f.off ? `<div class="note"><p>${f.off}</p></div>` : `<div class="note"><h3>Food to aim for</h3><p>${f.protein[0]} to ${f.protein[1]} g protein and about ${f.kcal} kcal a day. Find meal ideas under Learn.</p></div>`}${C.isMinor(me) ? '<div class="note"><h3>Under 18?</h3><p>Most gyms need a parent to sign. Ask for a trainer to show you each machine the first time.</p></div>' : ''}
    <div style="height:20px"></div><div class="foot">${btn('close', 'Go to my Today page')}</div></div></div>`;
}
function vWelcome() {
  return `<main style="padding-bottom:calc(24px + var(--sb));display:flex;flex-direction:column;min-height:100dvh"><section class="field" style="flex:1;display:flex;flex-direction:column;justify-content:space-between"><div><p style="font-weight:600;margin:0 0 18px">First Rep</p><h1 style="font-size:58px">Your first day at the gym, sorted</h1><p>What to pack, what to buy, and what to do from the moment you walk in.</p></div>${FIG.svg('goblet')}</section>
    <div style="padding-top:18px;display:grid;gap:10px">${P.offer ? btn('sheet:install', 'Add to home screen') + btn('new', 'Make my plan here', 'line') + `<div style="text-align:center">${link('sheet:restore', 'I have a backup')}</div>` : btn('new', 'Make my plan') + btn('sheet:restore', 'I have a backup', 'line')}<p class="small soft" style="text-align:center">${P.offer ? 'Add it to your home screen first, then make your plan there. It opens like an app and works without internet.' : 'Takes two minutes. Your data stays private to you.'}</p></div></main>`;
}

// ---------- day one, learn pages, exercise page ----------
const lhead = (t, a = 'close') => `<div class="lhead"><b>${t}</b><button class="x" data-a="${a}" aria-label="Close">${I.x}</button></div>`;
function vDayone(i) {
  const s = D.DAYONE[i], last = i === D.DAYONE.length - 1, pic = { 3: 'walk', 4: 'chestpress', 5: 'legpress', 6: 'row', 8: 'walk' }[i];
  return `<div class="layer"><div>${lhead(`Step ${i + 1} of ${D.DAYONE.length}`)}<div class="prog" style="margin:0"><i style="width:${(i + 1) / D.DAYONE.length * 100}%"></i></div>${pic ? `<div class="stage" style="margin-top:14px">${FIG.svg(pic)}</div>` : ''}<h1 style="margin-top:28px">${s.t}</h1><p style="font-size:18px;margin-top:12px">${s.b}</p>${s.say ? `<div class="say"><b lang="de">${s.say}</b><span class="soft">${s.en}</span></div>` : ''}<div style="height:24px"></div>
    <div class="foot">${last && !sess.length && C.diff(today(), me.start) <= 0 ? btn('start', 'Start my first workout') : ''}<div class="${i ? 'pair' : ''}">${i ? btn('dayone:' + (i - 1), 'Back', 'line') : ''}${last ? btn('close', 'Done', 'line') : btn('dayone:' + (i + 1), 'Next')}</div></div></div></div>`;
}
const howTo = e => `<h3 style="margin-top:18px">Set up</h3><p>${e.setup}</p><h3 style="margin-top:16px">Do it</h3><ol class="how">${e.do.map((x, i) => `<li><b>${i + 1}</b><span>${x}</span></li>`).join('')}</ol><h3 style="margin-top:10px">Watch out</h3><ul class="how">${e.err.map(x => `<li><b>!</b><span>${x}</span></li>`).join('')}</ul>`;
function vEx(id) {
  const e = EX[id], h = C.past(sess, id).slice(-5).reverse();
  return `<div class="layer"><div>${lhead('')}<div class="stage">${FIG.svg(id)}</div><h1 style="margin-top:18px">${e.n}</h1><p class="soft">On the machine or in class: ${e.de}. Works: ${e.works.toLowerCase()}.</p>${howTo(e)}
    ${h.length ? `<h2>Your last times</h2><ul class="rows">${h.map(x => `<li class="row"><span>${short(x.s.date)}</span><span class="end">${x.e.sets.map(s => e.unit === 'kg' ? `${kg(s.w)} × ${s.r}` : s.r + (e.unit === 'sec' ? ' s' : '')).join(', ')}</span></li>`).join('')}</ul>` : ''}<div style="height:20px"></div><div class="foot">${btn('sheet:swap:' + id, 'Swap this in my plan', 'line')}</div></div></div>`;
}
function vLearnPage(id) {
  const l = D.LEARN.find(x => x.id === id);
  return `<div class="layer"><div>${lhead('')}<h1 style="margin-top:8px">${id === 'food' ? 'Food and drink' : l.t}</h1>${id === 'food' ? foodPage() : `<ul class="rows" style="margin-top:18px">${l.b.map(b => `<li class="row"><span><b ${id === 'phrases' ? 'lang="de" style="font-size:18px"' : ''}>${b[0]}</b><span class="soft">${b[1]}</span></span></li>`).join('')}</ul>`}<div style="height:calc(30px + var(--sb))"></div></div></div>`;
}
const vCardio = () => `<div class="layer"><div>${lhead('')}<h1>Pick a cardio machine</h1><p style="margin-top:10px">Go at a pace where you can still talk in sentences. If you can sing, speed up. If you can only say single words, slow down.</p>${Object.entries(D.CARDIO).map(([k, c]) => `<h2>${c.n}</h2><div class="stage">${FIG.svg(k)}</div><p style="margin-top:12px">${c.how}</p><p class="soft small">German: ${c.de}</p>`).join('')}<div style="height:calc(30px + var(--sb))"></div></div></div>`;
function vSes(key) {
  const s = sess.find(x => x.key === key); if (!s) return '';
  return `<div class="layer"><div>${lhead('')}<h1>${esc(s.title) || TYPE[s.type]}</h1><p class="soft">${nice(s.date)}${s.mins ? `, ${plural(s.mins, 'minute')}` : ''}${s.cardio ? `, ${s.cardio} of them cardio` : ''}</p><ul class="rows" style="margin-top:16px">${s.ex.map(e => `<li class="row"><span><b>${EX[e.id].n}</b><span class="soft small">${e.pain ? 'It hurt' : { easy: 'Felt easy', ok: 'Felt right', hard: 'Felt hard' }[e.eff] || ''}</span></span><span class="end">${e.sets.map(x => EX[e.id].unit === 'kg' ? `${kg(x.w)} × ${x.r}` : x.r + (EX[e.id].unit === 'sec' ? ' s' : '')).join('<br>')}</span></li>`).join('')}</ul><div style="height:20px"></div><div class="foot">${btn('sheet:dels:' + s.key, 'Delete this workout', 'line')}</div></div></div>`;
}

// ---------- workout player ----------
function startWorkout(feel, type) {
  const w = C.workout(me, sess, type, feel, today());
  S.setLive({ pid: me.id, date: today(), t0: Date.now(), w, step: 0, card: {}, log: w.items.map(i => ({ id: i.id, eff: null, pain: false, sets: [...Array(i.sets)].map(() => ({ w: i.load.w, r: i.load.r, ok: false })) })) });
  ui.layer = { k: 'live' }; ui.sheet = null;
}
const stages = l => [...(l.w.type === 'cardio' ? [] : [{ k: 'warm', min: l.w.warm }]), ...l.w.items.map((_, i) => ({ k: 'ex', i })), ...(l.w.cardio ? [{ k: 'card', min: l.w.cardio }] : []), { k: 'cool' }];
const mmss = s => `${Math.floor(s / 60)}:${String(Math.max(0, s % 60)).padStart(2, '0')}`;
const secs = e => Math.max(0, Math.ceil((e - Date.now()) / 1000));
const stepper = (a, v, u) => `<div class="stepper"><button data-a="${a}:-1" aria-label="Less">&#8722;</button><span>${v}<small>${u}</small></span><button data-a="${a}:1" aria-label="More">+</button></div>`;
function vLive() {
  const l = S.live, st = stages(l), s = st[Math.min(l.step, st.length - 1)], pos = `${l.step + 1} of ${st.length}`, last = l.step >= st.length - 1;
  const nav = (t, c = '') => `<div class="${l.step ? 'pair' : ''}">${l.step ? btn('lstep:-1', 'Back', 'line') : ''}${last ? btn('finish', 'Finish workout') : btn('lstep:1', t, c)}</div>`;
  let body, foot;
  if (s.k === 'warm' || s.k === 'card') {
    const c = l.card[s.k], run = c && c.end, left = run ? secs(c.end) : s.min * 60;
    body = `<div class="stage">${FIG.svg(s.k === 'warm' ? 'walk' : 'bike')}</div><h1 style="margin-top:18px">${s.k === 'warm' ? 'Warm up' : 'Cardio'}</h1><p class="soft">${s.k === 'warm' ? 'Treadmill, bike or cross trainer. Easy pace, you can speak in full sentences.' : 'Pick any machine. Keep a pace where you can still talk.'}</p><div class="big" id="cd" data-end="${run ? c.end : ''}">${mmss(left)}</div>${btn(`count:${s.k}:${s.min}`, run ? 'Restart timer' : `Start ${s.min} minutes`, 'line')}${s.k === 'warm' ? '<p class="soft small" style="margin-top:14px">Then do one very light set of 10 reps on your first exercise before the real sets.</p>' : ''}`;
    foot = nav(s.k === 'warm' ? 'I am warm' : 'Continue');
  } else if (s.k === 'cool') {
    body = `<h1 style="margin-top:14px">Cool down</h1><p class="soft">Walk slowly for 2 to 3 minutes, then hold each stretch for 30 seconds. No bouncing.</p><ul class="rows" style="margin-top:16px">${[['Front of the thigh', 'Hold a wall and pull one heel to your bottom.'], ['Back of the thigh', 'One heel on a low step, leg straight, lean forward from the hips.'], ['Chest', 'Forearm on a door frame, turn your body away.'], ['Upper back', 'Hug yourself and round your shoulders.']].map(x => `<li class="row"><span><b>${x[0]}</b><span class="soft small">${x[1]}</span></span></li>`).join('')}</ul>`;
    foot = nav('');
  } else {
    const it = l.w.items[s.i], g = l.log[s.i], e = EX[it.id], done = g.sets.every(x => x.ok), cur = g.sets.findIndex(x => !x.ok), u = e.unit === 'sec' ? 'seconds' : 'reps', firstTime = !C.past(sess, it.id).length;
    body = `<div class="stage">${FIG.svg(it.id)}</div><h1 style="margin-top:14px;font-size:36px">${e.n}</h1><p class="soft">${e.de}</p>
      <div class="target"><b>${it.sets} × ${it.load.r}${e.unit === 'sec' ? ' s' : ''}</b>${e.unit === 'kg' ? `<b>${kg(it.load.w)} kg</b>` : ''}<span class="soft">${[e.per, e.per2].filter(Boolean).join(', ')}</span></div><p class="soft small" style="margin:4px 0 12px">${it.load.why}</p>
      ${g.sets.map((x, j) => `<div class="set ${e.unit === 'kg' ? '' : 'solo'} ${x.ok ? 'done' : j === cur ? '' : 'wait'}"><b>${j + 1}</b>${e.unit === 'kg' ? stepper(`sw:${s.i}:${j}`, kg(x.w), 'kg') : ''}${stepper(`sr:${s.i}:${j}`, x.r, u)}<button class="okb" data-a="ok:${s.i}:${j}" aria-label="${x.ok ? 'Undo' : 'Mark'} set ${j + 1}${x.ok ? '' : ' as done'}">${I.check}</button></div>`).join('')}
      ${done ? `<div class="q"><h3>How did it feel?</h3><div class="chips" role="radiogroup">${[['easy', 'Easy'], ['ok', 'Just right'], ['hard', 'Very hard']].map(o => chip(`eff:${s.i}:${o[0]}`, g.eff === o[0], o[1])).join('')}${chip(`pain:${s.i}`, g.pain, 'It hurt')}</div>${g.pain ? '<div class="note warn"><h3>Leave this one for today</h3><p>Next time the app goes lighter. If a joint hurts, or it does not fade in a few days, see a doctor.</p></div>' : ''}</div>` : ''}
      <div style="height:16px"></div><details ${firstTime && !g.sets.some(x => x.ok) ? 'open' : ''}><summary>How to do it</summary><div>${howTo(e)}</div></details><details><summary>Machine taken, or not for you?</summary><div><p>Ask "Wie viele Sätze hast du noch?" or do another exercise first. You can also swap it for today:</p><div class="chips" style="margin-top:10px">${e.alt.filter(a => C.allowed(me, a) && !l.log.some(x => x.id === a)).map(a => chip(`lswap:${s.i}:${a}`, false, EX[a].n)).join('') || '<p class="soft">No other option fits today. Skip it with Next.</p>'}</div></div></details><div style="height:14px"></div>`;
    const r = l.rest && secs(l.rest) > 0;
    foot = (r ? `<div class="pause" id="rest"><b id="cd" data-end="${l.rest}">${mmss(secs(l.rest))}</b><span>Rest</span><button data-a="rest:30">+30 s</button><button data-a="rest:0">Skip</button></div>` : '') + nav(done ? 'Next' : 'Skip to next', done ? '' : 'line');
  }
  return `<div class="layer" id="live"><div>${lhead(`${l.w.title}, ${pos}`, 'sheet:leave')}<div class="prog" style="margin:0 0 4px"><i style="width:${(l.step + 1) / st.length * 100}%"></i></div>${body}<div style="height:10px"></div><div class="foot">${foot}</div></div></div>`;
}
function finish() {
  const l = S.live, at = Date.now(), ex = l.log.map(g => ({ id: g.id, eff: g.eff, pain: g.pain, sets: g.sets.filter(s => s.ok).map(s => ({ w: s.w, r: s.r })) })).filter(g => g.sets.length || g.pain);
  if (l.w.type !== 'cardio' && !ex.length) { ui.sheet = { k: 'empty' }; return; }
  const mins = Math.min(180, Math.max(1, Math.round((at - l.t0) / 6e4))), before = sess.slice();
  S.put(`s_${me.id}_${at}`, { date: l.date, at, type: l.w.type, title: l.w.title, mins, cardio: l.w.cardio || 0, ex });
  S.setLive(null); load();
  const ups = ex.filter(e => { const h = C.past(before, e.id), l2 = h[h.length - 1]; return l2 && e.sets.length && Math.max(...e.sets.map(s => s.w)) > Math.max(...l2.e.sets.map(s => s.w)); });
  ui.layer = { k: 'done', n: sess.length, mins, sets: ex.reduce((s, e) => s + e.sets.length, 0), ups: ups.map(e => EX[e.id].n), pain: ex.some(e => e.pain) };
}
function vDone(o) {
  const w = C.week(me, sess, today()), nx = C.next(me, sess, C.add(today(), 1));
  return `<div class="layer"><div><div class="field" style="flex:1;margin-top:calc(-10px - var(--st))"><div style="height:40px"></div><h1 style="font-size:54px">${o.n === 1 ? 'You did your first workout' : w.done >= w.goal ? 'Week complete' : 'Workout done'}</h1>${barbell(w.done, w.goal, 'train')}<p>${plural(o.mins, 'minute')}${o.sets ? ` and ${plural(o.sets, 'set')}` : ''}. That is ${w.done} of ${w.goal} this week.</p>
    ${o.ups.length ? `<p><b>More weight than last time:</b> ${o.ups.join(', ')}.</p>` : ''}${o.pain ? '<p>Something hurt today. Rest it, and see a doctor if it does not fade.</p>' : ''}<p>${o.n === 1 && o.sets ? 'Expect sore muscles tomorrow or the day after. That is normal and passes. ' : ''}Drink some water and eat a meal with protein.${nx ? ` Next: ${TYPE[nx.type].toLowerCase()} ${when(nx.date)}.` : ''}</p></div><div class="foot" style="margin-top:0">${btn('close', 'Done')}</div></div></div>`;
}

// ---------- sheets ----------
function vSheet(s) {
  const no = t => btn('nosheet', t, 'line');
  const b = {
    people: () => `<h2>Who is training?</h2><ul class="rows">${profiles().map(p => goRow('use:' + p.id, esc(p.name), GOALS[p.goal][0], `<span class="tick" style="${p.id === me.id ? 'background:var(--good);box-shadow:none' : ''}">${p.id === me.id ? I.check.replace('<svg', '<svg style="opacity:1"') : ''}</span>`)).join('')}</ul>${btn('new', 'Add a person')}`,
    weigh: () => `<h2>Log your weight</h2><p class="soft">Best in the morning, once a week. Small ups and downs are water.</p><div class="unit"><input class="in" id="wkg" inputmode="decimal" autocomplete="off" value="${kg(me.weight)}" aria-label="Weight in kilograms"><span>kg</span></div><p class="err" id="werr" hidden></p>${btn('weigh', 'Save weight')}${ws.length ? `<ul class="rows">${ws.slice(-4).reverse().map(w => `<li class="row"><span>${short(w.date)}</span><span class="end">${kg(w.kg)} kg</span>${ws.length > 1 ? `<button class="link" data-a="delw:${w.key}">Delete</button>` : ''}</li>`).join('')}</ul>` : ''}`,
    feel: () => { const t = C.typeOn(me, C.phase(C.lifts(sess).length), today()) || (C.needsDoctor(me) ? 'cardio' : C.phase(C.lifts(sess).length).id === 'learn' || me.days.length < 4 ? 'full' : C.lifts(sess).length && C.lifts(sess)[C.lifts(sess).length - 1].type === 'upper' ? 'lower' : 'upper'); return `<h2>How do you feel today?</h2><div class="chips full">${[['good', 'Good', 'The workout as planned'], ['tired', 'Tired', 'One set fewer, same weights'], ['sore', 'Still sore', 'One set fewer, no increases'], ['ill', 'Ill or feverish', 'Not today']].map(o => chip(`feel:${o[0]}:${t}`, false, o[1], o[2])).join('')}</div>`; },
    ill: () => `<h2>Rest today</h2><p>With a fever or symptoms in your chest or stomach, training makes it worse. Your plan waits for you and starts lighter if you are away for more than 10 days.</p>${btn('nosheet', 'OK')}`,
    leave: () => `<h2>Pause this workout?</h2><p class="soft">Your sets are saved. You can continue from the Today page.</p>${btn('pause', 'Pause')}${btn('finish', 'Finish and save now', 'line')}${btn('discard', 'Throw this workout away', 'line')}${no('Keep training')}`,
    empty: () => `<h2>No sets ticked yet</h2><p class="soft">Tap the check mark next to each set you did, so the app can plan your next weights.</p>${btn('nosheet', 'Go back')}${btn('discard', 'Throw this workout away', 'line')}`,
    swap: () => { const e = EX[s.v], c = me.swaps[s.v]; return `<h2>Swap ${e.n.toLowerCase()}</h2><p class="soft">The new exercise takes its place in every workout.</p><div class="chips full">${e.alt.filter(a => C.allowed(me, a)).map(a => chip(`swap:${s.v}:${a}`, c === a, EX[a].n, EX[a].works)).join('') || '<p>No other exercise fits your profile.</p>'}</div>${c ? btn(`swap:${s.v}:`, 'Use the original again', 'line') : ''}${no('Cancel')}`; },
    install: () => `<h2>Add to home screen</h2>${P.ready ? '<p class="soft">First Rep gets its own icon, opens full screen and works without internet.</p>' + btn('install', 'Install')
      : `<ol class="steps">${(P.ios ? [['Tap the Share button', 'The square with an arrow pointing up. If you do not see it, tap the three dots next to the address first.'], ['Tap Add to Home Screen', 'Scroll down in the list. You may have to tap View More.'], ['Tap Add', 'Then open First Rep from its new icon.']]
        : [['Open the browser menu', 'The three dots or lines next to the address.'], ['Tap Add to home screen', 'It can also be called Install app.'], ['Confirm', 'Then open First Rep from its new icon.']]).map((x, i) => `<li><span class="disc"><b>${i + 1}</b></span><span><b>${x[0]}</b><br><span class="soft small">${x[1]}</span></span></li>`).join('')}</ol>`}
      ${P.ios && me ? `<div class="note warn"><h3>Take your plan with you</h3><p>On iPhone and iPad the home screen app starts empty. Copy a backup now, then choose "I have a backup" in the new app.</p>${link('copy', 'Copy backup text')}</div>` : ''}${no('Close')}`,
    backup: () => `<h2>Backup</h2><p class="soft">${S.synced ? 'Your data is saved in your private Claude storage, so it also shows on your other devices.' : 'Your data is on this phone only.'} A backup lets you move it to another phone or to a new address of this app.</p>${btn('copy', 'Copy backup text')}${btn('file', 'Save as a file', 'line')}${btn('sheet:restore', 'Restore a backup', 'line')}`,
    restore: () => `<h2>Restore a backup</h2><p class="soft">Paste the backup text or pick the file.</p><textarea class="in" id="rtext" rows="4" aria-label="Backup text"></textarea><input type="file" id="rfile" accept=".json,application/json,text/plain" aria-label="Backup file"><p class="err" id="rerr" hidden>That is not a First Rep backup. Copy the whole text and try again.</p>${btn('restore', 'Restore')}${no('Cancel')}`,
    dels: () => `<h2>Delete this workout?</h2><p class="soft">Your next weights are worked out without it. You cannot undo this.</p>${btn('dels:' + s.v, 'Delete workout', 'red')}${no('Keep it')}`,
    delp: () => `<h2>Delete ${esc(me.name)}?</h2><p class="soft">This removes the plan, ${plural(sess.length, 'workout')} and ${plural(ws.length, 'weight entry').replace('entrys', 'entries')}. You cannot undo this.</p>${btn('delp', 'Delete profile', 'red')}${no('Keep it')}`,
  }[s.k];
  return `<div class="sheetbg" data-a="nosheet"><div class="sheet" role="dialog" aria-modal="true" data-a="">${b()}</div></div>`;
}

// ---------- render ----------
let lastView = '';
function render() {
  load();
  if (!me && !draft) { $('#app').innerHTML = vWelcome() + (ui.sheet ? vSheet(ui.sheet) : ''); FIG.play(); return; }
  if (ui.layer?.k === 'live' && (!S.live || !me || S.live.pid !== me.id)) ui.layer = null;
  const y = scrollY, ly = $('.layer')?.scrollTop || 0, sy = $('.sheet')?.scrollTop || 0;
  const det = [...document.querySelectorAll('.layer details')].map(d => d.open), okN = document.querySelectorAll('.set.done').length;
  const L = ui.layer, view = [ui.tab, me?.id, draft ? 'f' + draft.step : '', L ? L.k + (L.v ?? '') + (L.k === 'live' ? S.live.step : '') : ''].join();
  const layer = draft ? vForm() : L ? ({ ready: vReady, dayone: () => vDayone(L.v), ex: () => vEx(L.v), learn: () => vLearnPage(L.v), cardio: vCardio, ses: () => vSes(L.v), live: vLive, done: () => vDone(L) }[L.k])() : '';
  const base = me ? `<main>${{ today: vToday, plan: vPlan, kit: vKit, learn: vLearn, me: vMe }[ui.tab]()}</main><nav aria-label="Main"><div>${['today', 'plan', 'kit', 'learn', 'me'].map(t => `<button data-a="tab:${t}" ${t === ui.tab ? 'aria-current="page"' : ''}><svg viewBox="0 0 24 24" aria-hidden="true">${I[t]}</svg>${t[0].toUpperCase() + t.slice(1)}</button>`).join('')}</div></nav>` : '';
  $('#app').innerHTML = base + layer + (ui.sheet && me ? vSheet(ui.sheet) : '');
  document.body.style.overflow = layer || ui.sheet ? 'hidden' : '';
  if (view === lastView) { if (document.querySelectorAll('.set.done').length === okN) document.querySelectorAll('.layer details').forEach((d, i) => { if (i in det) d.open = det[i]; }); $('.layer')?.scrollTo(0, ly); if ($('.sheet')) $('.sheet').scrollTop = sy; document.querySelectorAll('.pl').forEach(p => { p.style.animation = 'none'; }); if (!layer) scrollTo(0, y); }
  else if (!layer && lastView.split(',')[0] !== ui.tab) scrollTo(0, 0);
  else scrollTo(0, y);
  lastView = view;
  const row = $('.pause') && $('#live .set:not(.done):not(.wait)'); // keep the next set above the rest timer
  if (row) { const over = row.getBoundingClientRect().bottom - $('.foot').getBoundingClientRect().top; if (over > 0) $('#live').scrollTop += over + 6; }
  drawChart(); FIG.play(); clock();
}
function toast(t) { $('.toast')?.remove(); const e = document.createElement('div'); e.className = 'toast'; e.setAttribute('role', 'status'); e.textContent = t; document.body.append(e); setTimeout(() => e.remove(), 2600); }

// ---------- timers ----------
let audio;
function beep() { try { [0, .22].forEach(d => { const o = audio.createOscillator(), g = audio.createGain(), t = audio.currentTime + d; o.frequency.value = 880; g.gain.setValueAtTime(.25, t); g.gain.exponentialRampToValueAtTime(.001, t + .18); o.connect(g).connect(audio.destination); o.start(t); o.stop(t + .2); }); navigator.vibrate?.(200); } catch { /* silent */ } }
function wake() { try { audio ??= new (window.AudioContext || window.webkitAudioContext)(); audio.resume(); } catch { /* no sound */ } navigator.wakeLock?.request('screen').catch(() => {}); }
function clock() {
  clearInterval(timer); const el = $('#cd'); if (!el || !+el.dataset.end) return;
  timer = setInterval(() => {
    const s = secs(+el.dataset.end); el.textContent = mmss(s);
    if (!s) { clearInterval(timer); beep(); const r = $('#rest'); if (r) { r.lastElementChild.previousElementSibling.previousElementSibling.textContent = 'Go for your next set'; const l = S.live; if (l) { delete l.rest; S.setLive(l); } } }
  }, 250);
}

// ---------- taps ----------
const A = {
  tab: t => { ui.tab = t; ui.layer = null; ui.day = null; }, day: d => { ui.day = d; }, more: () => { ui.more = true; },
  sheet: (k, v) => { ui.sheet = { k, v }; }, nosheet: () => { ui.sheet = null; }, close: () => { ui.layer = null; },
  tick: k => saveP({ ticks: { ...me.ticks, [k]: !me.ticks[k] } }), kit: k => saveP({ kit: { ...me.kit, [k]: !me.kit[k] } }),
  dayone: i => { ui.layer = { k: 'dayone', v: +i }; }, learn: v => { ui.layer = { k: 'learn', v }; }, ex: v => { ui.layer = { k: 'ex', v }; }, cardio: () => { ui.layer = { k: 'cardio' }; }, ses: v => { ui.layer = { k: 'ses', v }; },
  use: id => { S.setDev({ active: id }); ui.sheet = null; ui.layer = null; ui.day = null; ui.more = false; },
  new: () => { draft = newDraft(); ui.sheet = null; ui.layer = null; keepDraft(); },
  edit: () => { draft = { step: 0, id: me.id, w0: me.weight, noted: me.goal === 'lose', d: { ...me, target: me.target ?? '', weight: kg(me.weight), health: me.health } }; draft.w0 = +kg(me.weight); ui.layer = null; keepDraft(); },
  closeform: () => { draft = null; keepDraft(); }, back: () => { draft.step--; draft.err = draft.note = null; keepDraft(); },
  next: () => { const e = checkStep(); draft.err = e && e.trim() ? e : null; if (e) return; draft.note = null; if (draft.step < STEPS - 1) { draft.step++; keepDraft(); } else { const edit = !!draft.id; saveForm(); if (edit) toast('Changes saved'); } },
  set: (k, v) => { draft.d[k] = v; if (k === 'goal') { draft.noted = false; draft.note = null; } draft.err = null; keepDraft(); },
  wd: i => { const d = draft.d.days, n = +i; draft.d.days = d.includes(n) ? d.filter(x => x !== n) : [...d, n]; draft.err = null; keepDraft(); },
  lim: k => { const d = draft.d.limits; draft.d.limits = d.includes(k) ? d.filter(x => x !== k) : [...d, k]; keepDraft(); }, clr: () => { draft.d.cleared = !draft.d.cleared; keepDraft(); },
  weigh: () => { const v = val($('#wkg').value); if (!(v >= 30 && v <= 300)) { const e = $('#werr'); e.textContent = 'Enter a weight from 30 to 300 kg.'; e.hidden = false; return false; } S.put(`w_${me.id}_${today()}`, { kg: Math.round(v * 10) / 10 }); ui.sheet = null; toast('Weight saved'); },
  delw: k => S.del(k),
  start: () => { if (S.live && S.live.pid === me.id) ui.layer = { k: 'live' }; else ui.sheet = { k: 'feel' }; },
  feel: (f, t) => { if (f === 'ill') ui.sheet = { k: 'ill' }; else { wake(); startWorkout(f, t); } },
  resume: () => { wake(); ui.layer = { k: 'live' }; }, pause: () => { ui.sheet = ui.layer = null; }, discard: () => { S.setLive(null); ui.sheet = ui.layer = null; },
  finish: () => { ui.sheet = null; finish(); },
  lstep: n => { const l = S.live; l.step += +n; delete l.rest; S.setLive(l); },
  count: (k, m) => { wake(); const l = S.live; l.card[k] = { end: Date.now() + m * 6e4 }; S.setLive(l); },
  sw: (i, j, n) => { const l = S.live, g = l.log[i], st = EX[g.id].step, w = Math.max(0, Math.round((g.sets[j].w + n * st) * 100) / 100); g.sets.forEach((s, k) => { if (k >= +j && !s.ok) s.w = w; }); S.setLive(l); },
  sr: (i, j, n) => { const l = S.live, g = l.log[i]; g.sets[j].r = Math.max(1, g.sets[j].r + n * (EX[g.id].unit === 'sec' ? 5 : 1)); S.setLive(l); },
  ok: (i, j) => { wake(); const l = S.live, g = l.log[i], s = g.sets[j]; s.ok = !s.ok; if (s.ok && !g.sets.every(x => x.ok)) l.rest = Date.now() + l.w.items[i].rest * 1000; else delete l.rest; S.setLive(l); },
  rest: n => { const l = S.live; if (+n) l.rest = Math.max(l.rest || 0, Date.now()) + n * 1000; else delete l.rest; S.setLive(l); },
  eff: (i, v) => { const l = S.live; l.log[i].eff = v; S.setLive(l); }, pain: i => { const l = S.live; l.log[i].pain = !l.log[i].pain; S.setLive(l); },
  lswap: (i, id) => { const l = S.live, it = l.w.items[i], ex = EX[id], r = ex.reps || (EX[it.id].reps ? [10, 12] : it.reps), ld = C.load(me, sess, id, r, today()); l.w.items[i] = { ...it, id, reps: r, load: ld }; l.log[i] = { id, eff: null, pain: false, sets: [...Array(it.sets)].map(() => ({ w: ld.w, r: ld.r, ok: false })) }; delete l.rest; S.setLive(l); },
  swap: (a, b) => { const s = { ...me.swaps }; if (b) s[a] = b; else delete s[a]; saveP({ swaps: s }); ui.sheet = null; toast(b ? `Swapped for ${EX[b].n.toLowerCase()}` : 'Original exercise is back'); },
  dels: k => { S.del(k); ui.sheet = ui.layer = null; toast('Workout deleted'); },
  delp: () => { S.list(`s_${me.id}_`).concat(S.list(`w_${me.id}_`)).forEach(d => S.del(d.key)); S.del('p_' + me.id); if (S.live?.pid === me.id) S.setLive(null); S.setDev({ active: null }); ui.sheet = ui.layer = null; ui.tab = 'today'; },
  install: () => { P.install(); ui.sheet = null; },
  copy: () => { navigator.clipboard.writeText(S.exportText()).then(() => toast('Backup copied. Paste it into Notes or a mail to yourself.'), () => toast('Copying was blocked. Try Save as a file.')); return false; },
  file: () => { saveFile(); return false; },
  restore: () => { const go = t => { try { const n = S.importText(t); if (!n) throw 0; ui.sheet = null; toast('Backup restored'); render(); } catch { $('#rerr').hidden = false; } }; const f = $('#rfile').files[0]; if (f) f.text().then(go); else go($('#rtext').value); return false; },
};
async function saveFile() {
  const data = S.exportText(), filename = `first-rep-backup-${today()}.json`;
  try {
    if (window.claude?.use) { const d = await window.claude.use('downloads'); if (!d) return toast('Saving files is not available here. Copy the text instead.'); await d.save({ filename, data }); return; }
    const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([data], { type: 'application/json' })); a.download = filename; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 5000);
  } catch { toast('The file was not saved.'); }
}
const keepDraft = () => S.setDev({ draft: draft && { ...draft, err: null, note: null } });

document.addEventListener('click', e => {
  const t = e.target.closest('[data-a]'); if (!t || !t.dataset.a) return;
  const [k, ...v] = t.dataset.a.split(':'); if (A[k](...v) !== false) render();
});
document.addEventListener('input', e => { const f = e.target.dataset?.f; if (f && draft) { draft.d[f] = e.target.value; keepDraft(); } });
document.addEventListener('keydown', e => {
  if (e.key === 'Enter' && e.target.matches('input.in')) { e.preventDefault(); (e.target.closest('.sheet,.layer')?.querySelector('[data-a=weigh],[data-a=next]'))?.click(); }
  if (e.key === 'Escape') { if (ui.sheet) { ui.sheet = null; render(); } else if (ui.layer && ui.layer.k !== 'live') { ui.layer = null; render(); } }
});
addEventListener('resize', drawChart);
let day0 = today();
document.addEventListener('visibilitychange', () => { if (!document.hidden && day0 !== today()) { day0 = today(); render(); } });

// ---------- start ----------
S.onChange = P.onChange = () => { if (!document.activeElement?.matches('input,textarea')) render(); else load(); };
if (S.dev.draft) draft = S.dev.draft;
render();
S.connect();
}
