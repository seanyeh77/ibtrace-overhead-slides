<script setup>
import { useClicks } from '../utils/clicks.js'
import { tex } from '../utils/tex.js'

// The memory bandwidth probe (docs/plan/ADVISE_THRESHOLDS.md §2, /5, of seanyeh77/ibtrace).
// Step 0: same total ranks, different ranks per host (P: 4 hosts x 16 vs 2 hosts x 32).
// Step 1: compute time = wall time x (1 - critical rank's comm share), per setting; the comm share
//         comes from traced runs of that setting, separate from the untraced timing runs.
// Step 2: gain = 1 - compute(fewer per host) / compute(more per host); the comm share is taken at the min and
//         max of each setting's traced runs and all 4 combinations must clear 3 %.
const clk = useClicks('AdvBwProbe')
const N = 2
const c = () => Math.min(clk.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
const hot = (k) => (c() === k ? 'var(--tb-teal)' : '#1a1a1a')
const hw = (k) => (c() === k ? 4 : 2)

const PW = 820, GAP = 120
const PX = [0, PW + GAP]
const SQ = 22, SG = 8
// a host box holding n ranks as small squares, cols per row
const host = (x, y, n, cols) => {
  const rows = Math.ceil(n / cols)
  const w = cols * (SQ + SG) + SG + 24, h = rows * (SQ + SG) + SG + 24
  const sq = []
  for (let i = 0; i < n; i++) sq.push({ x: x + 12 + SG + (i % cols) * (SQ + SG), y: y + 12 + SG + Math.floor(i / cols) * (SQ + SG) })
  return { x, y, w, h, sq }
}
const left = [0, 1, 2, 3].map((i) => host(PX[0] + 30 + i * 196, 90, 16, 4))
const right = [0, 1].map((i) => host(PX[1] + 30 + i * 392, 90, 32, 8))
const steps = ['Two settings', 'Compute time', 'Gain']
const COMPUTE = tex('$\\text{compute} = \\text{wall} \\times (1 - \\text{comm share})$')
const GAIN = tex('$\\text{gain} = 1 - \\text{compute}(16\\text{ per host}) \\,/\\, \\text{compute}(32\\text{ per host})$')
const HOSTS = [tex('4 hosts $\\times$ 16 ranks'), tex('2 hosts $\\times$ 32 ranks')]
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1780 640" width="1780" height="640">
    <rect :x="PX[0]" y="0" :width="PW" height="400" fill="#ffffff" stroke="#1a1a1a" stroke-width="2" />
    <rect :x="PX[1]" y="0" :width="PW" height="400" fill="#ffffff" stroke="#1a1a1a" stroke-width="2" />
    <foreignObject v-for="(hd, i) in HOSTS" :key="'hd' + i" :x="PX[i]" y="22" :width="PW" height="44">
      <div class="fo"><span v-html="hd" /></div>
    </foreignObject>
    <g v-for="(h, i) in [...left, ...right]" :key="i">
      <rect :x="h.x" :y="h.y" :width="h.w" :height="h.h" fill="#aeacac" stroke="#1a1a1a" stroke-width="2" />
      <rect v-for="(s, k) in h.sq" :key="k" :x="s.x" :y="s.y" :width="SQ" :height="SQ" fill="#adf0c7" stroke="#1a1a1a" stroke-width="1.5" />
    </g>
    <g class="step" :style="on(1)">
      <rect :x="PX[0] + 30" y="280" :width="PW - 60" height="90" fill="#e7e7e7" :stroke="hot(1)" :stroke-width="hw(1)" />
      <foreignObject :x="PX[0] + 30" y="280" :width="PW - 60" height="90"><div class="fo"><span v-html="COMPUTE" /></div></foreignObject>
      <rect :x="PX[1] + 30" y="280" :width="PW - 60" height="90" fill="#e7e7e7" :stroke="hot(1)" :stroke-width="hw(1)" />
      <foreignObject :x="PX[1] + 30" y="280" :width="PW - 60" height="90"><div class="fo"><span v-html="COMPUTE" /></div></foreignObject>
    </g>
    <g class="step" :style="on(2)">
      <rect x="230" y="450" width="1300" height="130" fill="#ffffff" :stroke="hot(2)" :stroke-width="hw(2)" />
      <foreignObject x="230" y="462" width="1300" height="56"><div class="fo"><span v-html="GAIN" /></div></foreignObject>
      <text x="880" y="548" text-anchor="middle" class="zs">comm share: 3 traced runs per setting, min and max; all 4 combinations must clear 3 %</text>
    </g>
    <text x="1760" y="626" text-anchor="end" class="zs step-label">Step {{ c() + 1 }} of {{ N + 1 }}  {{ steps[c()] }}</text>
  </svg>
</template>

<style scoped>
.step-label { fill: var(--tb-mut); }
.fo { height: 100%; display: flex; align-items: center; justify-content: center; font-size: 30px; font-weight: 600; color: var(--tb-ink); }
</style>
