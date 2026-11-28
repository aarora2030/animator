#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
gleam build
gleam dev publish
cp public/index.html public/app.mjs public/animator.css docs/
cp public/index.html public/app.mjs index.html app.mjs
cp public/animator.css animator.css
echo "Synced public/ to docs/ and repo root (index.html, app.mjs, animator.css)."