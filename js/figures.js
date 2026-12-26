/* First Rep: moving figures. Each exercise is two poses; limbs are solved so their length never changes. */
(function (root) {
  // S shoulder, H hip, F ankle, W hand. k / e = side the knee / elbow bends to.
  const P = (S, H, F, W, k = -1, e = 1, x = {}) => ({ S, H, F, W, k, e, ...x });
  const L = (d, c = 'eq') => `<path class="${c}" d="${d}"/>`;
  const box = (x, y, w, h, c = 'pad', r = 3) => `<rect class="${c}" x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}"/>`;
  const db = p => `<g transform="translate(${p.W[0]} ${p.W[1]})">${box(-13, -2, 26, 4, 'eqf')}${box(-16, -8, 7, 16, 'acc', 2)}${box(9, -8, 7, 16, 'acc', 2)}</g>`;
  const dbv = p => `<g transform="translate(${p.W[0]} ${p.W[1]})">${box(-2, -9, 4, 24, 'eqf')}${box(-8, -12, 16, 7, 'acc', 2)}${box(-8, 12, 16, 7, 'acc', 2)}</g>`;
  const cable = (x, y) => p => L(`M${x} ${y}L${p.W[0]} ${p.W[1]}`, 'wire') + `<circle class="acc" cx="${p.W[0]}" cy="${p.W[1]}" r="5"/>`;
  const stack = (x, y0, d) => (p, t) => box(x, 40, 26, 104, 'frame') + [0, 1, 2, 3, 4, 5].map(i => box(x + 4, 128 - i * 9 - (i < 6 ? t * d : 0), 18, 7, 'acc', 1)).join('');
  const mat = box(20, 140, 200, 6, 'pad');

  const FIG = {
    legpress: { a: P([48, 70], [76, 108], [122, 84], [70, 100]), b: P([48, 70], [76, 108], [130, 79], [70, 100]),
      bg: L('M36 48L72 118M72 118L104 118M80 118V146M50 90V146') + L('M108 146L196 146', 'eq'), fg: (p, t) => `<g transform="translate(${p.F[0] + 6} ${p.F[1]}) rotate(-12)">${box(0, -26, 7, 48, 'acc', 2)}</g>` + stack(190, 0, 16)(p, t) },
    goblet: { a: P([120, 44], [118, 88], [118, 146], [136, 58], -1, 1, { v: 1 }), b: P([128, 72], [98, 112], [118, 146], [146, 86], -1, 1), fg: dbv },
    stepup: { a: P([104, 56], [102, 98], [136, 126], [98, 98]), b: P([137, 26], [136, 68], [136, 126], [134, 68]), f2: [[102, 146], [122, 118]], k2: -1, bg: box(116, 130, 60, 16) },
    rdl: { a: P([116, 42], [114, 86], [114, 146], [122, 88]), b: P([142, 76], [100, 88], [114, 146], [138, 120]), fg: db },
    bridge: { a: P([66, 132], [110, 134], [146, 140], [104, 138], -1, 1, { h: [48, 132] }), b: P([66, 132], [106, 112], [146, 140], [104, 138], -1, 1, { h: [48, 132] }), bg: mat },
    legcurl: { a: P([82, 52], [86, 98], [149, 104], [104, 92]), b: P([82, 52], [86, 98], [116, 130], [104, 92]),
      bg: L('M70 40L74 106M74 106L112 106M82 106V146M62 146H130'), fg: (p, t) => `<circle class="acc" cx="${p.F[0] - 2}" cy="${p.F[1] + 7}" r="7"/>` + stack(186, 0, 16)(p, t) },
    chestpress: { a: P([90, 62], [90, 108], [118, 146], [108, 66]), b: P([90, 62], [90, 108], [118, 146], [133, 66]),
      bg: L('M78 34V116M78 116H112M88 116V146M66 146H112'), fg: (p, t) => box(p.W[0] - 3, p.W[1] - 9, 7, 18, 'acc', 2) + stack(190, 0, 16)(p, t) },
    pushup: { a: P([128, 58], [96, 92], [48, 132], [150, 96], 1), b: P([140, 80], [98, 100], [48, 132], [150, 96], 1), bg: box(136, 98, 66, 8) + L('M146 106V146M192 106V146') },
    row: { a: P([92, 66], [82, 110], [142, 118], [134, 80]), b: P([80, 65], [82, 110], [142, 118], [104, 90]), bg: box(56, 114, 50, 7) + L('M66 121V146M98 121V146') + box(148, 98, 7, 48, 'eqf'), fg: (p, t) => cable(192, 92)(p) + stack(194, 0, 16)(p, t) },
    latpull: { a: P([98, 66], [98, 110], [126, 146], [110, 24]), b: P([94, 67], [98, 110], [126, 146], [112, 66]), bg: box(76, 114, 40, 7) + L('M96 121V146') + box(118, 98, 22, 8, 'pad', 4) + L('M112 8H200'), fg: (p, t) => L(`M112 8L${p.W[0]} ${p.W[1]}`, 'wire') + box(p.W[0] - 11, p.W[1] - 3, 22, 6, 'acc', 3) + stack(188, 0, 16)(p, t) },
    facepull: { a: P([98, 50], [96, 94], [92, 146], [141, 44]), b: P([96, 50], [96, 94], [92, 146], [114, 38], -1, 1), fg: (p, t) => cable(190, 40)(p) + stack(192, 0, 16)(p, t) },
    shoulderpress: { a: P([92, 64], [92, 108], [120, 146], [108, 56]), b: P([92, 64], [92, 108], [120, 146], [98, 21]), bg: L('M80 36V116M80 116H114M90 116V146M66 146H114'), fg: (p, t) => box(p.W[0] - 9, p.W[1] - 3, 18, 6, 'acc', 3) + stack(188, 0, 16)(p, t) },
    curl: { a: P([116, 42], [114, 86], [114, 146], [122, 85]), b: P([116, 42], [114, 86], [114, 146], [134, 48]), fg: db },
    pushdown: { a: P([110, 44], [104, 88], [104, 146], [131, 58]), b: P([110, 44], [104, 88], [104, 146], [122, 86]), fg: (p, t) => cable(146, 12)(p) + L('M146 12H200') + stack(188, 0, 16)(p, t) },
    calf: { a: P([112, 42], [112, 86], [112, 146], [138, 72], -1, 1, { toe: [126, 134] }), b: P([112, 26], [112, 70], [112, 129], [138, 66], -1, 1, { toe: [126, 134] }), bg: box(118, 136, 50, 10) + L('M142 68V136') },
    deadbug: { a: P([82, 132], [126, 134], [166, 104], [82, 90], -1, 1, { h: [64, 132] }), b: P([82, 132], [126, 134], [186, 126], [42, 112], -1, 1, { h: [64, 132] }), f2: [[166, 104], [166, 104]], k2: -1, w2: [[82, 90], [82, 90]], bg: mat },
    plank: { a: P([142, 112], [98, 122], [38, 136], [164, 138], 1, 1, { h: [160, 104] }), b: P([142, 111], [98, 119], [38, 136], [164, 138], 1, 1, { h: [160, 103] }), bg: mat, elbow: [142, 138] },
    balance: { a: P([116, 42], [116, 86], [116, 146], [118, 86]), b: P([116, 42], [116, 86], [116, 146], [146, 66]), f2: [[116, 146], [128, 116]], k2: -1, bg: L('M176 20V146') },
    walk: { a: P([110, 40], [106, 84], [128, 142], [126, 76]), b: P([110, 40], [106, 84], [86, 138], [94, 78]), f2: [[86, 138], [128, 142]], k2: -1, w2: [[94, 78], [126, 76]], bg: `<g transform="rotate(-4 120 146)">${box(50, 148, 140, 7, 'eqf')}</g>` + L('M178 142L166 66H150') },
  };
  FIG.bike = { a: P([112, 48], [92, 88], [118, 138], [148, 74]), b: P([112, 48], [92, 88], [118, 112], [148, 74]), f2: [[118, 112], [118, 138]], k2: -1, bg: L('M92 96L98 120H118M98 146H150M148 78L140 120H118M118 120V146') + '<circle class="eq" cx="118" cy="125" r="13"/>' };
  FIG.cross = { a: P([112, 38], [110, 82], [134, 134], [142, 62]), b: P([112, 38], [110, 82], [88, 134], [126, 76]), f2: [[88, 134], [134, 134]], k2: -1, w2: [[126, 76], [142, 62]], bg: L('M76 140H176M168 140V44') };

  const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
  function joint(A, B, l, s) { // middle joint of two limbs of length l
    const dx = B[0] - A[0], dy = B[1] - A[1], d = Math.hypot(dx, dy) || 1, h = Math.sqrt(Math.max(0, l * l - d * d / 4));
    return [A[0] + dx / 2 - dy / d * h * s, A[1] + dy / 2 + dx / d * h * s];
  }
  const f = n => n.toFixed(1), path = (c, w, ...p) => `<path class="${c}" stroke-width="${w}" d="M${p.map(q => f(q[0]) + ' ' + f(q[1])).join('L')}"/>`;

  function frame(id, t) {
    const g = FIG[id]; if (!g) return '';
    const a = g.a, b = g.b, p = { S: mix(a.S, b.S, t), H: mix(a.H, b.H, t), F: mix(a.F, b.F, t), W: mix(a.W, b.W, t) };
    const K = joint(p.H, p.F, 30.5, a.k), E = g.elbow || joint(p.S, p.W, 22, a.e);
    const d = Math.hypot(p.S[0] - p.H[0], p.S[1] - p.H[1]) || 1;
    const head = a.h ? mix(a.h, b.h, t) : [p.S[0] + (p.S[0] - p.H[0]) / d * 19 + 2, p.S[1] + (p.S[1] - p.H[1]) / d * 19];
    const lying = !!a.h, seatedPlate = id === 'legpress' || id === 'row';
    const toe = a.toe || (lying && id !== 'bridge' ? [p.F[0] + (id === 'plank' ? 4 : 2), p.F[1] - (id === 'plank' ? -6 : 10)] : seatedPlate ? [p.F[0] + 3, p.F[1] - 11] : id === 'legcurl' ? [p.F[0] + 9, p.F[1] - 5] : id === 'pushup' ? [p.F[0] + 6, p.F[1] + 8] : [p.F[0] + 11, p.F[1] + (id === 'bridge' ? 0 : 1)]);
    let far = '';
    if (g.f2) { const F2 = mix(g.f2[0], g.f2[1], t); far += path('far', 10, p.H, joint(p.H, F2, 30.5, g.k2), F2, [F2[0] + (lying ? 2 : 11), F2[1] - (lying ? 10 : -1)]); }
    if (g.w2) { const W2 = mix(g.w2[0], g.w2[1], t); far += path('far', 8, p.S, joint(p.S, W2, 22, a.e), W2); }
    return (g.bg || '') + far + path('body', 11, p.H, K, p.F, toe) + path('shirt', 17, p.S, p.H) + `<circle class="bodyf" cx="${f(head[0])}" cy="${f(head[1])}" r="10.5"/>` + (g.fg ? g.fg(p, t) : '') + path('arm', 8.5, p.S, E, p.W);
  }
  const has = id => !!FIG[id];
  const svg = (id, t = 0, live = true) => `<svg class="fig" viewBox="20 -8 206 162" role="img" aria-label="Figure showing the movement" ${live ? `data-fig="${id}"` : ''}><path class="floor" d="M20 149H226"/><g>${frame(id, t)}</g></svg>`;

  // One loop drives every visible figure: down slowly, short pauses at both ends.
  let on = false;
  const still = root.matchMedia && root.matchMedia('(prefers-reduced-motion: reduce)');
  function tick(ms) {
    const all = document.querySelectorAll('[data-fig]');
    if (!all.length || document.hidden || still.matches) { on = false; if (still.matches) all.forEach(e => { e.lastElementChild.innerHTML = frame(e.dataset.fig, .85); }); return; }
    const c = ms / 1000 % 4.4, ease = x => x * x * (3 - 2 * x);
    const t = c < 1.2 ? ease(c / 1.2) : c < 1.8 ? 1 : c < 3.8 ? 1 - ease((c - 1.8) / 2) : 0;
    all.forEach(e => { e.lastElementChild.innerHTML = frame(e.dataset.fig, t); });
    requestAnimationFrame(tick);
  }
  const play = () => { if (!on) { on = true; requestAnimationFrame(tick); } };
  if (root.document) document.addEventListener('visibilitychange', () => { if (!document.hidden) play(); });
  root.FIG = { svg, has, play, frame };
})(typeof window !== 'undefined' ? window : globalThis);
