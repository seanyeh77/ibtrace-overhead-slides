<script setup>
import { useSlideContext } from '@slidev/client'

// Illustration (not measured data): every probe gives a gain with a 95 % interval, and the result
// is one of three, by where the interval sits against 3 % (docs/plan/ADVISE_THRESHOLDS.md §2).
// Click k reveals row k.
const { $clicks } = useSlideContext()
const N = 3
const c = () => Math.min($clicks.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })

const AX0 = 420, AX1 = 1500, V0 = -4, V1 = 10
const sx = (v) => AX0 + ((v - V0) / (V1 - V0)) * (AX1 - AX0)
const TH = 3
const ROW = 120, Y0 = 90
const rows = [
  { lo: 4.6, pt: 6.4, hi: 8.2, t: 'Triggered', s: 'lower bound above 3 %' },
  { lo: -1.4, pt: 0.4, hi: 2.2, t: 'Not triggered', s: 'upper bound below 3 %' },
  { lo: 1.2, pt: 3.6, hi: 6.0, t: 'Not measurable', s: 'interval crosses 3 %' },
]
const y = (i) => Y0 + i * ROW
const ticks = [-3, 0, 3, 6, 9]
const AY = Y0 + rows.length * ROW + 10
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1780 560" width="1780" height="560">
    <line :x1="sx(TH)" :x2="sx(TH)" :y1="Y0 - 50" :y2="AY" stroke="#333333" stroke-width="2" stroke-dasharray="9 6" />
    <text :x="sx(TH)" :y="Y0 - 62" text-anchor="middle" class="zt">3 %</text>
    <g v-for="(r, i) in rows" :key="i" class="step" :style="on(i + 1)">
      <line :x1="sx(r.lo)" :x2="sx(r.hi)" :y1="y(i)" :y2="y(i)" stroke="#1a1a1a" stroke-width="4" />
      <line v-for="v in [r.lo, r.hi]" :key="v" :x1="sx(v)" :x2="sx(v)" :y1="y(i) - 18" :y2="y(i) + 18" stroke="#1a1a1a" stroke-width="4" />
      <rect :x="sx(r.pt) - 11" :y="y(i) - 11" width="22" height="22" fill="#6eea9e" stroke="#1a1a1a" stroke-width="2" />
      <text :x="AX1 + 40" :y="y(i) - 4" class="zt">{{ r.t }}</text>
      <text :x="AX1 + 40" :y="y(i) + 30" class="zs">{{ r.s }}</text>
    </g>
    <line :x1="AX0" :x2="AX1" :y1="AY" :y2="AY" stroke="#333333" stroke-width="2" />
    <g v-for="t in ticks" :key="t">
      <line :x1="sx(t)" :x2="sx(t)" :y1="AY" :y2="AY + 12" stroke="#333333" stroke-width="2" />
      <text :x="sx(t)" :y="AY + 44" text-anchor="middle" class="zs">{{ t }}</text>
    </g>
    <text :x="(AX0 + AX1) / 2" :y="AY + 90" text-anchor="middle" class="zs">gain (%), point estimate and 95 % interval</text>
    <text :x="AX0 - 40" :y="y(0) + 8" text-anchor="end" class="zs step" :style="on(1)">probe 1</text>
    <text :x="AX0 - 40" :y="y(1) + 8" text-anchor="end" class="zs step" :style="on(2)">probe 2</text>
    <text :x="AX0 - 40" :y="y(2) + 8" text-anchor="end" class="zs step" :style="on(3)">probe 3</text>
  </svg>
</template>
