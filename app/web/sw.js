// Offline support. tool/release.sh fills in the version and the file list.
const V = 'first-rep-__VERSION__';
const FILES = __FILES__;
// Flutter draws with one of two engines, depending on the browser. Only keep the one this phone uses.
const ENGINE = /Chrom(e|ium)\//.test(navigator.userAgent) ? 'canvaskit/chromium/' : 'canvaskit/';
const WANT = [...FILES, ENGINE + 'canvaskit.js', ENGINE + 'canvaskit.wasm'];
// 'no-cache' asks the server whether each file changed, so a release never mixes old and new files.
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(c => c.addAll(WANT.map(f => new Request(f, { cache: 'no-cache' })))).then(() => self.skipWaiting())));
// Only delete this app's own old caches: other apps share the github.io address.
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(n => n.startsWith('first-rep-') && n !== V).map(n => caches.delete(n)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(caches.open(V).then(c => c.match(e.request, { ignoreSearch: true })).then(r => r || fetch(e.request)));
});
