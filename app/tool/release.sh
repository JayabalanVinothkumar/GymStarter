#!/usr/bin/env bash
# Tests and builds the app, then puts the result in the repository root, which GitHub Pages serves.
# Run it from anywhere, with flutter on the PATH, then commit everything.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(cd .. && pwd)

flutter analyze --no-fatal-infos lib test
flutter test
rm -rf build/web
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --base-href "${BASE:-/GymStarter/}"

cd build/web
# Files that no phone loads: debug symbols, engines this build does not use, and Flutter's own service worker.
find . \( -name '*.symbols' -o -name '*.map' \) -delete
# Hidden files would hide the shaders from git, and GitHub Pages may not serve them.
find . -name '.*' -type f -delete
# Converted copies of the body. The app reads the .glb files in assets/body.
rm -f assets/flutter_scene_generated/*.fsceneb
rm -rf flutter_service_worker.js flutter.js version.json canvaskit/skwasm* canvaskit/wimp* canvaskit/webparagraph canvaskit/experimental_webparagraph

# The offline list is every file except the two engines (sw.js picks one) and the licence texts.
python3 - <<'PY'
import hashlib, json, pathlib
files = sorted(str(p) for p in pathlib.Path('.').rglob('*') if p.is_file() and str(p) != 'sw.js')
keep = [f for f in files if not f.startswith('canvaskit/') and not f.endswith('NOTICES')]
stamp = hashlib.sha256()
for f in files:
    stamp.update(f.encode() + b'\0' + pathlib.Path(f).read_bytes())
sw = pathlib.Path('sw.js')
text = sw.read_text()
stamp.update(text.encode())
sw.write_text(text.replace('__VERSION__', stamp.hexdigest()[:12]).replace('__FILES__', json.dumps(['./', *keep])))
PY

cd "$root"
rm -rf assets canvaskit icons index.html main.dart.js bridge.js flutter_bootstrap.js manifest.webmanifest sw.js
cp -R app/build/web/. .
echo "Built $(grep -o 'first-rep-[0-9a-f]*' sw.js | head -1) into $root"
