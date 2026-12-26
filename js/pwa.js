/* First Rep: installing on the phone, and offline use. Does nothing inside Claude. */
(function (root) {
  const nav = root.navigator, ua = nav.userAgent;
  const web = !root.claude && root.top === root && root.isSecureContext;
  const installed = root.matchMedia('(display-mode: standalone)').matches || nav.standalone === true;
  const ios = /iPhone|iPad|iPod/.test(ua) || (/Macintosh/.test(ua) && nav.maxTouchPoints > 1); // iPads call themselves Macs
  let ask = null, done = false;
  const pwa = root.PWA = {
    onChange: () => {}, ios,
    get offer() { return web && !installed && !done; }, // running in a browser tab, so worth offering
    get ready() { return !!ask; },                      // the browser can show its own install dialog
    async install() { const e = ask; if (!e) return; ask = null; await e.prompt(); await e.userChoice; pwa.onChange(); },
  };
  if (!web) return;
  root.addEventListener('beforeinstallprompt', e => { e.preventDefault(); ask = e; pwa.onChange(); });
  root.addEventListener('appinstalled', () => { ask = null; done = true; pwa.onChange(); });
  if (installed) nav.storage?.persist?.().catch(() => {}); // ask the phone not to clear saved workouts
  nav.serviceWorker?.register('sw.js').catch(() => {});
})(window);
