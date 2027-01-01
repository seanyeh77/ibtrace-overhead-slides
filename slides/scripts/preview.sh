#!/usr/bin/env bash
# Build one deck and put it on Cloudflare as a quick preview. Usage: scripts/preview.sh [deck] [wrangler options]
# The slide checker is not run here: run scripts/check-all.sh before pushing to main.
# Needs one login: npx wrangler login
set -euo pipefail
cd "$(dirname "$0")/.."
deck=${1:-overview}
shift || true
log=$(mktemp)
trap 'rm -f "$log"' EXIT
npx slidev build "$deck.md" --base ./ --out .preview >"$log" 2>&1 || { cat "$log"; exit 1; }
printf '/*\n  X-Robots-Tag: noindex\n' > .preview/_headers
rm -f .preview/_redirects .preview/404.html
WRANGLER_HIDE_BANNER=true WRANGLER_SEND_METRICS=false npx --yes wrangler@4 deploy "$@"
