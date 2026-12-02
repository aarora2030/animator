#!/usr/bin/env bash
# Quick check before upload: zip has no root app.mjs; index must fall back to build/.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
gleam build
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT
cp index.html animator.css gleam.toml manifest.toml extension.txt "$tmpdir/"
cp -r src "$tmpdir/"
mkdir -p "$tmpdir/build/dev/javascript/animator"
cp -r build/dev/javascript/animator/* "$tmpdir/build/dev/javascript/animator/"
test ! -f "$tmpdir/app.mjs" || { echo "remove app.mjs from test dir"; exit 1; }
python3 -m http.server 8777 --directory "$tmpdir" --bind 127.0.0.1 &
pid=$!
trap 'kill $pid 2>/dev/null; rm -rf "$tmpdir"' EXIT
sleep 1
code_app=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:8777/app.mjs")
code_build=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:8777/build/dev/javascript/animator/app.mjs")
echo "app.mjs -> $code_app (expect 404)"
echo "build/.../app.mjs -> $code_build (expect 200)"
echo "Open http://127.0.0.1:8777 and check Elements for .cm-editor (then Ctrl-C server)."