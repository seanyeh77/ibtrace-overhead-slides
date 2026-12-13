#!/usr/bin/env bash
# Build every deck (or the ones named) and run the teaching-materials-style checker on each.
# Usage: scripts/check-all.sh [deck ...]      (from slides/; deck = file name without .md)
# Env:   CHECKER_REF, CHECKER_SHA256  agent-skills commit and file hash of check_slides.py (pinned below; CI uses the same)
#        CHECKER  path to a local check_slides.py instead (only to try a checker change before pushing it)
#        CHROME   Chrome/Chromium binary (optional)   OUT  output folder (default: ~/.cache/slides-check, private to you)
#        SHOTS    set to 1 to save a screenshot of every slide and click in $OUT/shots-<deck>/
#        PY       Python with Playwright (default: uv run --no-project --with playwright python)
# Exit 1 if any deck has problems. Run it after any change to styles/, layouts/ or a shared component:
# a shared change reaches every deck, so every deck is checked, not just the one you were editing.
set -u
cd "$(dirname "$0")/.."
OUT=${OUT:-${XDG_CACHE_HOME:-$HOME/.cache}/slides-check}
mkdir -p "$OUT" && chmod 700 "$OUT"
[ -O "$OUT" ] || { echo "$OUT is not owned by you; refusing to use it"; exit 2; }
# The checker is code this script runs: pinned to a commit and to its sha256, downloaded again on any mismatch.
CHECKER_REF=${CHECKER_REF:-a96ad8b963affe206c3ba1cf3b32314f8ff33959}   # teaching-materials-style 1.15.0
CHECKER_SHA256=${CHECKER_SHA256:-386a0f68ca18a397f1ec893ccdfcd10f644e4b6d38968c45c96a1fdec86dbd09}
if [ -z "${CHECKER:-}" ]; then
  CHECKER=$OUT/check_slides-$CHECKER_REF.py
  if ! echo "$CHECKER_SHA256  $CHECKER" | sha256sum -c --status 2>/dev/null; then
    curl -fsSL "https://raw.githubusercontent.com/seanyeh77/agent-skills/$CHECKER_REF/plugins/teaching-materials-style/skills/teaching-materials-style/scripts/check_slides.py" -o "$CHECKER" || exit 2
    echo "$CHECKER_SHA256  $CHECKER" | sha256sum -c --status || { echo "check_slides.py does not match the pinned sha256"; rm -f "$CHECKER"; exit 2; }
  fi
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
