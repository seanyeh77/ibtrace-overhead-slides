#!/usr/bin/env bash
# Build every deck (or the ones named) and run the teaching-materials-style checker on each.
# Usage: scripts/check-all.sh [deck ...]      (from slides/; deck = file name without .md)
# Env:   CHECKER_REF  agent-skills commit whose check_slides.py is used (pinned below; CI uses the same one)
#        CHECKER  path to a local check_slides.py instead (only to try a checker change before pushing it)
#        CHROME   Chrome/Chromium binary (optional)   OUT  output folder (default: /tmp/slides-check)
#        SHOTS    set to 1 to save a screenshot of every slide and click in $OUT/shots-<deck>/
#        PY       Python with Playwright (default: uv run --no-project --with playwright python)
# Exit 1 if any deck has problems. Run it after any change to styles/, layouts/ or a shared component:
# a shared change reaches every deck, so every deck is checked, not just the one you were editing.
set -u
cd "$(dirname "$0")/.."
OUT=${OUT:-/tmp/slides-check}; mkdir -p "$OUT"
CHECKER_REF=${CHECKER_REF:-a96ad8b963affe206c3ba1cf3b32314f8ff33959}   # teaching-materials-style 1.15.0
if [ -z "${CHECKER:-}" ]; then
  CHECKER=$OUT/check_slides-$CHECKER_REF.py
  [ -s "$CHECKER" ] || curl -fsSL "https://raw.githubusercontent.com/seanyeh77/agent-skills/$CHECKER_REF/plugins/teaching-materials-style/skills/teaching-materials-style/scripts/check_slides.py" -o "$CHECKER" || exit 2
fi
decks=("$@")
[ ${#decks[@]} -eq 0 ] && decks=($(ls *.md | grep -vE '^(NOTES|SCRIPT|BRIEF|OUTLINE|README)' | sed 's/\.md$//'))
PORT=${PORT:-4290}; bad=0; PY=${PY:-uv run --no-project --with playwright python}
for d in "${decks[@]}"; do
  npx slidev build "$d.md" --base ./ --out "$OUT/$d" >"$OUT/$d.build" 2>&1 || { echo "$d: build failed (see $OUT/$d.build)"; bad=1; continue; }
  node node_modules/.bin/vite preview --bypass-lock --outDir "$OUT/$d" --port $PORT --strictPort >/dev/null 2>&1 &
  pid=$!
  curl -s --retry 30 --retry-connrefused --retry-delay 1 -o /dev/null "http://localhost:$PORT/"
  $PY "$CHECKER" "http://localhost:$PORT/" ${CHROME:+--chrome "$CHROME"} ${SHOTS:+--shots "$OUT/shots-$d"} >"$OUT/$d.txt" 2>&1 || bad=1
  echo "$d: $(tail -1 "$OUT/$d.txt")"
  kill $pid; wait $pid 2>/dev/null
done
exit $bad
