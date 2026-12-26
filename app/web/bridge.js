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
