<script setup>
import { useClicks } from '../utils/clicks.js'

// ibtrace advise pipeline (docs/plan/ADVISE_DESIGN.md §1, §5–§7 of seanyeh77/ibtrace).
// Step 0: run the program once with the tracer.
// Step 1: classify, with the probe runs as extra evidence.
// Step 2: 2-3 candidates inside that class only.
// Step 3: A/B on the same nodes, then an independent confirm run.
// Step 4: only confirmed candidates are reported as a suggestion.
const clk = useClicks('AdvFlow')
const N = 4
const c = () => Math.min(clk.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
const hot = (k) => (c() === k ? 'var(--tb-teal)' : '#1a1a1a')
const hw = (k) => (c() === k ? 4 : 2)

const W = 262, GAP = 38, Y = 70, H = 170
const X = [0, 1, 2, 3, 4, 5].map((i) => i * (W + GAP))
const mid = (i) => X[i] + W / 2
const boxes = [
  { t: 'MPI program', s: ['unchanged'], f: '#e7e7e7', k: 0 },
  { t: 'Traced run', s: ['ibtrace record'], f: '#adf0c7', k: 0 },
  { t: 'Classify', s: ['network, CPU', 'memory location', 'memory bandwidth'], f: '#adf0c7', k: 1 },
  { t: 'Candidates', s: ['2-3 settings', 'in that class'], f: '#adf0c7', k: 2 },
  { t: 'Compare, repeat', s: ['same machines', 'two batches'], f: '#adf0c7', k: 3 },
  { t: 'Suggestion', s: ['confirmed only'], f: '#6eea9e', k: 4 },
]
const PY = 360, PH = 130
const steps = ['Trace', 'Classify', 'Candidates', 'Validate', 'Report']
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1780 580" width="1780" height="580">
    <defs>
      <marker id="advflow-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0,0 L10,5 L0,10 z" fill="#333333" />
      </marker>
    </defs>
    <g v-for="(b, i) in boxes" :key="i" class="step" :style="on(b.k)">
      <rect :x="X[i]" :y="Y" :width="W" :height="H" :fill="b.f" :stroke="hot(b.k)" :stroke-width="hw(b.k)" />
      <text :x="mid(i)" :y="Y + (b.s.length > 2 ? 46 : 62)" text-anchor="middle" class="zt">{{ b.t }}</text>
      <text v-for="(s, j) in b.s" :key="j" :x="mid(i)" :y="b.s.length > 2 ? Y + 84 + j * 30 : Y + 104 + j * 32" text-anchor="middle" class="zs">{{ s }}</text>
      <line v-if="i > 0" :x1="X[i] - GAP + 2" :y1="Y + H / 2" :x2="X[i] - 4" :y2="Y + H / 2"
        stroke="#333333" stroke-width="2" marker-end="url(#advflow-arrow)" />
    </g>
    <g class="step" :style="on(1)">
      <rect :x="X[2]" :y="PY" :width="W" :height="PH" fill="#e7e7e7" :stroke="hot(1)" :stroke-width="hw(1)" />
      <text :x="mid(2)" :y="PY + 54" text-anchor="middle" class="zt">Test runs</text>
      <text :x="mid(2)" :y="PY + 94" text-anchor="middle" class="zs">try other settings</text>
      <line :x1="mid(2)" :y1="PY - 2" :x2="mid(2)" :y2="Y + H + 4" stroke="#333333" stroke-width="2" marker-end="url(#advflow-arrow)" />
    </g>
    <g class="step" :style="on(3)">
      <rect :x="X[4]" :y="PY" :width="W" :height="PH" fill="#e7e7e7" :stroke="hot(3)" :stroke-width="hw(3)" />
      <text :x="mid(4)" :y="PY + 54" text-anchor="middle" class="zt">Not confirmed</text>
      <text :x="mid(4)" :y="PY + 94" text-anchor="middle" class="zs">keep current setting</text>
      <line :x1="mid(4)" :y1="Y + H + 2" :x2="mid(4)" :y2="PY - 4" stroke="#333333" stroke-width="2" marker-end="url(#advflow-arrow)" />
    </g>
    <text x="1760" y="556" text-anchor="end" class="zs step-label">Step {{ c() + 1 }} of {{ N + 1 }}  {{ steps[c()] }}</text>
  </svg>
</template>

<style scoped>
.step-label { fill: var(--tb-mut); }
</style>
