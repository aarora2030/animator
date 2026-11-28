#!/usr/bin/env bash
# One-shot: auth (if needed), push, enable GitHub Pages on main/.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

GH_BIN="${GH_BIN:-/tmp/gh_2.83.1_macOS_arm64/bin/gh}"
if [[ ! -x "$GH_BIN" ]]; then
  echo "Download gh to /tmp first, or set GH_BIN to your gh path."
  exit 1
fi

if ! "$GH_BIN" auth status &>/dev/null; then
  echo "GitHub CLI is not logged in. Complete the browser flow:"
  "$GH_BIN" auth login --hostname github.com --git-protocol https --web
fi

"$GH_BIN" auth setup-git

if "$GH_BIN" repo view aarora2030/animator &>/dev/null; then
  git push -u origin main
else
  "$GH_BIN" repo create animator --public --source=. --remote=origin --push
fi

"$GH_BIN" api repos/aarora2030/animator/pages -X POST \
  -f build_type=legacy \
  -f 'source[branch]=main' \
  -f 'source[path]=/' 2>/dev/null \
  || echo "(Pages may already be enabled — check Settings → Pages)"

echo "Done. Site should appear at: https://aarora2030.github.io/animator/"