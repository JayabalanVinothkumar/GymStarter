/* First Rep: saving. Everything is a small document with a time stamp.
   On GitHub Pages: this phone only (localStorage). Inside Claude: also the page's private database. */
(function (root) {
  const KEY = 'firstrep.v1', DEV = 'firstrep.device', LIVE = 'firstrep.live';
  let docs = {}, onChange = () => {}, col = null, broken = false;
  const read = (k, d) => { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch { return d; } };
  const write = (k, v) => { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, JSON.stringify(v)); return true; } catch { broken = true; return false; } };
  docs = read(KEY, {});
  let dev = read(DEV, {}), live = read(LIVE, null);

  const q = {}; // one write at a time per document
  function push(id) {
    if (!col) return;
    q[id] = (q[id] || Promise.resolve()).then(() => col.doc(id).set(JSON.parse(JSON.stringify(docs[id])))).catch(() => {});
  }
  function put(id, v) { docs[id] = { ...v, u: Date.now() }; write(KEY, docs); push(id); }
  function del(id) { put(id, { gone: true }); }
  const list = pre => Object.entries(docs).filter(([k, v]) => k.startsWith(pre) && !v.gone).map(([k, v]) => ({ ...v, key: k }));

  function merge(id, v) {
    if (!v || typeof v !== 'object' || !/^[psw]_[\w-]+$/.test(id)) return false;
    if (!docs[id] || (v.u || 0) > (docs[id].u || 0)) { docs[id] = JSON.parse(JSON.stringify(v)); return true; }
    return false;
  }
  async function connect() {
    if (!root.claude?.use) return;
    try {
      const [db, user] = await Promise.all([root.claude.use('db'), root.claude.use('user')]);
      const uid = db && user && await user.id(); if (!uid) return;
      const c = db.collection('data/users/' + uid);
      c.onSnapshot(s => {
        let ch = false; const seen = {};
        s.docs.forEach(d => { const v = d.data(); seen[d.id] = v.u || 0; if (merge(d.id, v)) ch = true; });
        if (s.metadata?.fromCache) { if (ch) { write(KEY, docs); onChange(); } return; }
        const first = !col; col = c;
        if (first) Object.keys(docs).forEach(id => { if (!(id in seen) || (docs[id].u || 0) > seen[id]) push(id); });
        if (ch) write(KEY, docs);
        if (ch || first) onChange();
      }, () => {});
    } catch { /* stays local */ }
  }

  root.STORE = {
    put, del, list, connect,
    get: id => docs[id] && !docs[id].gone ? docs[id] : null,
    set onChange(f) { onChange = f; },
    get synced() { return !!col; }, get broken() { return broken; },
    get dev() { return dev; }, setDev(o) { dev = { ...dev, ...o }; write(DEV, dev); },
    get live() { return live; }, setLive(v) { live = v; write(LIVE, v); },
    exportText: () => JSON.stringify({ app: 'first-rep', v: 1, docs: Object.fromEntries(Object.entries(docs).filter(([, v]) => !v.gone)) }),
    importText(t) {
      const o = JSON.parse(t); if (o.app !== 'first-rep' || !o.docs) throw new Error('not a backup');
      let n = 0; for (const [id, v] of Object.entries(o.docs)) if (/^[psw]_[\w-]+$/.test(id) && v && typeof v === 'object') { const { u, ...r } = v; put(id, r); n++; }
      return n;
    },
  };
})(window);
