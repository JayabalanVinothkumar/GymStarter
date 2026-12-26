// The offline copy must hold every file the page loads, or the app breaks without internet.
const test = require('node:test'), assert = require('node:assert'), fs = require('node:fs'), path = require('node:path');
const root = path.join(__dirname, '..'), read = f => fs.readFileSync(path.join(root, f), 'utf8');
const files = [...read('sw.js').match(/const FILES = \[(.*?)\]/s)[1].matchAll(/'([^']+)'/g)].map(m => m[1]);

test('every offline file exists', () => files.filter(f => f !== './').forEach(f => assert.ok(fs.existsSync(path.join(root, f)), f)));
test('every file the page loads is stored offline', () => {
  const page = [...read('index.html').matchAll(/(?:src|href)="([^"]+)"/g)].map(m => m[1]);
  const icons = JSON.parse(read('manifest.webmanifest')).icons.map(i => i.src);
  [...page, ...icons].forEach(f => assert.ok(files.includes(f), f));
});
