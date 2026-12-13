#!/usr/bin/env bash
# Build every deck (or the ones named) and run the teaching-materials-style checker on each.
# Usage: scripts/check-all.sh [deck ...]      (from slides/; deck = file name without .md)
# Env:   CHECKER  path to check_slides.py (default: ~/src/agent-skills/... or downloaded from GitHub)
#        CHROME   Chrome/Chromium binary (optional)   OUT  output folder (default: /tmp/slides-check)
#        PY       Python with Playwright (default: uv run --no-project --with playwright python)
# Exit 1 if any deck has problems. Run it after any change to styles/, layouts/ or a shared component:
# a shared change reaches every deck, so every deck is checked, not just the one you were editing.
set -u
cd "$(dirname "$0")/.."
OUT=${OUT:-/tmp/slides-check}; mkdir -p "$OUT"
CHECKER=${CHECKER:-$HOME/src/agent-skills/plugins/teaching-materials-style/skills/teaching-materials-style/scripts/check_slides.py}
if [ ! -f "$CHECKER" ]; then
  CHECKER=$OUT/check_slides.py
  curl -fsSL https://raw.githubusercontent.com/seanyeh77/agent-skills/main/plugins/teaching-materials-style/skills/teaching-materials-style/scripts/check_slides.py -o "$CHECKER" || exit 2
fi
decks=("$@")
[ ${#decks[@]} -eq 0 ] && decks=($(ls *.md | grep -vE '^(NOTES|SCRIPT|BRIEF|OUTLINE|README)' | grep -v '^archetypes' | sed 's/\.md$//'))
PORT=${PORT:-4290}; bad=0; PY=${PY:-uv run --no-project --with playwright python}
for d in "${decks[@]}"; do
  npx slidev build "$d.md" --base ./ --out "$OUT/$d" >"$OUT/$d.build" 2>&1 || { echo "$d: build failed (see $OUT/$d.build)"; bad=1; continue; }
  node node_modules/.bin/vite preview --bypass-lock --outDir "$OUT/$d" --port $PORT --strictPort >/dev/null 2>&1 &
  pid=$!
  curl -s --retry 30 --retry-connrefused --retry-delay 1 -o /dev/null "http://localhost:$PORT/"
  $PY "$CHECKER" "http://localhost:$PORT/" ${CHROME:+--chrome "$CHROME"} >"$OUT/$d.txt" 2>&1 || bad=1
  echo "$d: $(tail -1 "$OUT/$d.txt")"
  kill $pid; wait $pid 2>/dev/null
done
exit $bad
