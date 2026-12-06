<script setup>
import { useSlideContext } from '@slidev/client'

// How the correct answer is measured (docs/plan/ADVISE_DESIGN.md §10.1 of seanyeh77/ibtrace).
// Step 0: the program alone on its nodes (no stress).
// Step 1: a stressor runs on the idle cores: STREAM (memory bandwidth) or NIC traffic.
// Step 2: two control programs run under the same stress (fp: registers only, cache: fits in cache).
// Step 3: sensitivity = program slowdown - control slowdown; in the set if the 95 % CI lower bound > 3 %.
const { $clicks } = useSlideContext()
const N = 3
const c = () => Math.min($clicks.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
const hot = (k) => (c() === k ? 'var(--tb-teal)' : '#1a1a1a')
const hw = (k) => (c() === k ? 4 : 2)

const NW = 780, NH = 330, NY = 20, GAP = 180
const NX = [0, NW + GAP]
const steps = ['Baseline', 'Stress', 'Controls', 'Sensitivity']
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1760 640" width="1760" height="640">
    <defs>
      <marker id="advstress-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse">
        <path d="M0,0 L10,5 L0,10 z" fill="#333333" />
      </marker>
    </defs>
    <g v-for="(x, n) in NX" :key="n">
      <rect :x="x" :y="NY" :width="NW" :height="NH" fill="#aeacac" stroke="#1a1a1a" stroke-width="2" />
      <text :x="x + 24" :y="NY + 42" class="zt">Node {{ n + 1 }}</text>
      <rect :x="x + 24" :y="NY + 70" :width="350" :height="110" fill="#adf0c7" stroke="#1a1a1a" stroke-width="2" />
      <text :x="x + 199" :y="NY + 118" text-anchor="middle" class="zt">Program ranks</text>
      <text :x="x + 199" :y="NY + 152" text-anchor="middle" class="zs">diagnosed setting</text>
      <rect :x="x + 406" :y="NY + 70" :width="350" :height="110" fill="#e7e7e7" stroke="#1a1a1a" stroke-width="2" />
      <text :x="x + 581" :y="NY + 132" text-anchor="middle" class="zt">Idle cores</text>
      <g class="step" :style="on(1)">
        <rect :x="x + 406" :y="NY + 70" :width="350" :height="110" fill="#6eea9e" :stroke="hot(1)" :stroke-width="hw(1)" />
        <text :x="x + 581" :y="NY + 118" text-anchor="middle" class="zt">Stressor</text>
        <text :x="x + 581" :y="NY + 152" text-anchor="middle" class="zs">STREAM or NIC traffic</text>
      </g>
      <g class="step" :style="on(2)">
        <rect :x="x + 24" :y="NY + 206" :width="732" :height="100" fill="#e7e7e7" :stroke="hot(2)" :stroke-width="hw(2)" />
        <text :x="x + 390" :y="NY + 248" text-anchor="middle" class="zt">Control programs</text>
        <text :x="x + 390" :y="NY + 282" text-anchor="middle" class="zs">fp: registers only, cache: fits in cache</text>
      </g>
    </g>
    <g class="step" :style="on(1)">
      <line :x1="NW + 4" :y1="NY + 125" :x2="NX[1] - 4" :y2="NY + 125" stroke="#333333" stroke-width="2"
        marker-start="url(#advstress-arrow)" marker-end="url(#advstress-arrow)" />
      <text :x="NW + GAP / 2" :y="NY + 108" text-anchor="middle" class="zs">NIC</text>
    </g>
    <g class="step" :style="on(3)">
      <rect x="230" y="420" width="1280" height="140" fill="#ffffff" :stroke="hot(3)" :stroke-width="hw(3)" />
      <text x="870" y="478" text-anchor="middle" class="zt">sensitivity = program slowdown - control slowdown</text>
      <text x="870" y="524" text-anchor="middle" class="zs">in the answer set if the 95 % CI lower bound is above 3 %</text>
    </g>
    <text x="1740" y="616" text-anchor="end" class="zs step-label">Step {{ c() + 1 }} of {{ N + 1 }}  {{ steps[c()] }}</text>
  </svg>
</template>

<style scoped>
.step-label { fill: var(--tb-mut); }
</style>
