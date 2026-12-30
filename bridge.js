// The 3D engine draws on an OffscreenCanvas with WebGL 2. Safari before version 17 has OffscreenCanvas, but not
// with WebGL. There, draw on a normal canvas and copy each frame over.
(() => {
  const Native = window.OffscreenCanvas;
  if (!Native || new Native(1, 1).getContext('webgl2')) return;
  window.OffscreenCanvas = function (width, height) {
    const canvas = Object.assign(document.createElement('canvas'), { width, height });
    const copy = new Native(width, height), pen = copy.getContext('2d');
    canvas.transferToImageBitmap = () => {
      if (copy.width !== canvas.width) copy.width = canvas.width;
      if (copy.height !== canvas.height) copy.height = canvas.height;
      pen.clearRect(0, 0, copy.width, copy.height);
      pen.drawImage(canvas, 0, 0);
      return copy.transferToImageBitmap();
    };
    return canvas;
  };
})();

// What First Rep needs from the browser: installing, sound, a screen that stays on, and files.
(() => {
  const nav = navigator, ua = nav.userAgent;
  const installed = matchMedia('(display-mode: standalone)').matches || nav.standalone === true;
  const ios = /iPhone|iPad|iPod/.test(ua) || (/Macintosh/.test(ua) && nav.maxTouchPoints > 1); // iPads call themselves Macs
  let ask = null, done = false, audio = null;
  const tone = (f, at, len, vol) => {
    const o = audio.createOscillator(), g = audio.createGain(), t = audio.currentTime + at;
    o.frequency.setValueAtTime(f, t); g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + len);
    o.connect(g).connect(audio.destination); o.start(t); o.stop(t + len);
  };
  const app = window.firstRep = {
    ios, onchange: null,
    get offer() { return window.top === window && !installed && !done; },
    get ready() { return !!ask; },
    async install() { const e = ask; if (!e) return; ask = null; await e.prompt(); await e.userChoice; app.onchange?.(); },
    /** Called from a tap: allows sound later and keeps the screen on. */
    wake() {
      try { audio ??= new (window.AudioContext || window.webkitAudioContext)(); audio.resume(); } catch { /* no sound */ }
      nav.wakeLock?.request('screen').catch(() => {});
    },
    beep() { try { tone(880, 0, .18, .25); tone(880, .22, .18, .25); nav.vibrate?.(200); } catch { /* silent */ } },
    tap() { try { nav.vibrate?.(8); } catch { /* not on this phone */ } },
    save(name, text) {
      const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([text], { type: 'application/json' }));
      a.download = name; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 5000);
    },
    /** Draws a card with text and opens the share menu. Without one, the picture is saved. */
    async share(json) {
      const { title, sub, foot, blocks } = JSON.parse(json);
      const font = (name, file, weight) => new FontFace(name, `url(assets/assets/fonts/${file}.ttf)`, { weight }).load().then(f => document.fonts.add(f)).catch(() => {});
      await Promise.all([font('FR', 'Archivo-Regular', '400'), font('FR', 'Archivo-SemiBold', '600'), font('FRW', 'Archivo-Wide', '400')]);
      const W = 1080, pad = 72, pen = Object.assign(document.createElement('canvas'), { width: 8, height: 8 }).getContext('2d');
      const wrap = (c, t, f, w) => {
        c.font = f; const out = ['']; // short lines that fit the width
        for (const x of t.split(' ')) { const l = out.at(-1), n = l ? l + ' ' + x : x; if (l && c.measureText(n).width > w) out.push(x); else out[out.length - 1] = n; }
        return out;
      };
      const wide = "FRW, system-ui, sans-serif", text = "FR, system-ui, sans-serif";
      const draw = c => {
        let y = pad + 56;
        const say = (t, f, color, lh, x = pad, w = W - 2 * pad) => { for (const l of wrap(c, t, f, w)) { c.fillStyle = color; c.font = f; c.fillText(l, x, y); y += lh; } };
        say(title, `64px ${wide}`, '#16181a', 72); y += 4;
        say(sub, `34px ${text}`, '#596166', 46); y += 24;
        for (const b of blocks) {
          const top = y; y += 62;
          say(b.h, `600 38px ${text}`, '#16181a', 50, pad + 40, W - 2 * pad - 80); y += 6;
          for (const l of b.lines) say(l, `33px ${text}`, '#16181a', 46, pad + 40, W - 2 * pad - 80);
          c.globalCompositeOperation = 'destination-over'; // the card goes behind its text
          c.fillStyle = '#ff4a1c'; c.fillRect(pad, top + 24, 10, y - top - 44);
          c.fillStyle = '#fff'; c.beginPath(); c.roundRect ? c.roundRect(pad, top, W - 2 * pad, y - top, 32) : c.rect(pad, top, W - 2 * pad, y - top); c.fill();
          c.globalCompositeOperation = 'source-over'; y += 26;
        }
        y += 40; say(foot, `600 30px ${text}`, '#596166', 40);
        c.globalCompositeOperation = 'destination-over'; c.fillStyle = '#edf0f1'; c.fillRect(0, 0, W, c.canvas.height);
        return y + pad / 2;
      };
      const canvas = Object.assign(document.createElement('canvas'), { width: W, height: Math.ceil(draw(pen)) });
      draw(canvas.getContext('2d'));
      const blob = await new Promise(ok => canvas.toBlob(ok, 'image/png')), file = new File([blob], 'first-rep-plan.png', { type: 'image/png' });
      if (nav.canShare?.({ files: [file] })) { try { return await nav.share({ files: [file] }); } catch (e) { if (e.name === 'AbortError') return; } }
      const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = file.name; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 5000);
    },
    /** Prints a page of its own instead of the app. */
    printPage(html) {
      document.getElementById('paper')?.remove();
      const d = document.createElement('div'); d.id = 'paper'; d.innerHTML = html; document.body.append(d);
      addEventListener('afterprint', () => d.remove(), { once: true });
      print();
    },
    pick: () => new Promise(ok => {
      const i = document.createElement('input'); i.type = 'file'; i.accept = '.json,application/json,text/plain';
      i.onchange = () => i.files[0] ? i.files[0].text().then(ok) : ok(null); i.oncancel = () => ok(null); i.click();
    }),
    started() { const s = document.getElementById('start'); if (s) { s.classList.add('gone'); setTimeout(() => s.remove(), 400); } },
  };
  addEventListener('beforeinstallprompt', e => { e.preventDefault(); ask = e; app.onchange?.(); });
  addEventListener('appinstalled', () => { ask = null; done = true; app.onchange?.(); });
  if (installed) nav.storage?.persist?.().catch(() => {}); // ask the phone not to clear saved workouts
  if (window.top === window && location.hostname !== 'localhost' || new URLSearchParams(location.search).has('sw')) nav.serviceWorker?.register('sw.js').catch(() => {});
})();
