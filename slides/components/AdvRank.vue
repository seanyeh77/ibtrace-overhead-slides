<script setup>
import { useClicks } from '../utils/clicks.js'

// Illustration (not measured data): how advise reads one traced run.
// Step 0: every rank's timeline; the window is a segment fixed in advance, after a skip from the
//         rank's first record (detect/thresholds.py SEGMENT_MS in seanyeh77/ibtrace).
// Step 1: time inside UCX / verbs calls; comm share = that time / segment length.
// Step 2: the critical rank is the one with the lowest comm share. Every rank's comm block ends at
//         the same sync point each period (the blocks are drawn that way), so the dashed sync
//         lines show that the others reach it first and wait for the critical rank there.
const clk = useClicks('AdvRank')
const N = 2
const c = () => Math.min(clk.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })

const X0 = 170, X1 = 1740, XS = 480        // timeline start, end, segment start
const ROW = 96, Y0 = 120, BH = 50
const PERIOD = 156
const ranks = [
  { name: 'rank 0', share: 0.40 },
  { name: 'rank 1', share: 0.34 },
  { name: 'rank 2', share: 0.12 },
  { name: 'rank 3', share: 0.28 },
]
const CRIT = 2
const y = (i) => Y0 + i * ROW
// comm blocks inside the segment: one per period, width = share x period
const blocks = (share) => {
  const out = []
  for (let x = XS; x + PERIOD <= X1 - 120 + 1; x += PERIOD) out.push({ x: x + PERIOD - share * PERIOD, w: share * PERIOD })
  return out
}
const SEG_END = XS + Math.floor((X1 - 120 - XS) / PERIOD) * PERIOD
const steps = ['Segment', 'Comm share', 'Critical rank']
const syncs = (() => { const out = []; for (let x = XS + PERIOD; x <= SEG_END; x += PERIOD) out.push(x); return out })()
const SYNC_TOP = Y0 - 18, SYNC_BOT = y(3) + BH + 18
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1780 600" width="1780" height="600">
    <text :x="(X0 + XS) / 2" y="44" text-anchor="middle" class="zs">skip</text>
    <text :x="(XS + SEG_END) / 2" y="44" text-anchor="middle" class="zt">segment</text>
    <line :x1="X0" :x2="XS - 4" y1="62" y2="62" stroke="#333333" stroke-width="2" />
    <line :x1="XS + 4" :x2="SEG_END" y1="62" y2="62" stroke="#333333" stroke-width="2" />
    <line v-for="x in [X0, XS, SEG_END]" :key="x" :x1="x" :x2="x" y1="52" y2="72" stroke="#333333" stroke-width="2" />
    <g v-for="(r, i) in ranks" :key="i">
      <text :x="X0 - 24" :y="y(i) + BH / 2 + 9" text-anchor="end" class="zt">{{ r.name }}</text>
      <rect :x="X0" :y="y(i)" :width="XS - X0" :height="BH" fill="#aeacac" stroke="#1a1a1a" stroke-width="2" />
      <rect :x="XS" :y="y(i)" :width="SEG_END - XS" :height="BH" fill="#e7e7e7" stroke="#1a1a1a" stroke-width="2" />
      <g class="step" :style="on(1)">
        <rect v-for="(b, k) in blocks(r.share)" :key="k" :x="b.x" :y="y(i)" :width="b.w" :height="BH" fill="#6eea9e" stroke="#1a1a1a" stroke-width="2" />
        <text :x="SEG_END + 30" :y="y(i) + BH / 2 + 9" class="zt">{{ Math.round(r.share * 100) }} %</text>
      </g>
    </g>
    <g class="step" :style="on(2)">
      <rect :x="X0 - 150" :y="y(CRIT) - 10" :width="SEG_END - X0 + 290" :height="BH + 20" fill="none" stroke="var(--tb-teal)" stroke-width="4" />
      <line v-for="x in syncs" :key="'s' + x" :x1="x" :x2="x" :y1="SYNC_TOP" :y2="SYNC_BOT" class="sync" />
      <text :x="syncs[0]" :y="SYNC_TOP - 10" text-anchor="middle" class="zs">sync</text>
    </g>
    <text x="1760" y="584" text-anchor="end" class="zs step-label">Step {{ c() + 1 }} of {{ N + 1 }}  {{ steps[c()] }}</text>
  </svg>
</template>

<style scoped>
.step-label { fill: var(--tb-mut); }
.sync { stroke: #333333; stroke-width: 2; stroke-dasharray: 6 6; }
</style>
