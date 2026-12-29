<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: why MG goes to a coarser grid and back. The middle row of the plate that the next
// slide (OvCalcMGcycle) solves: 25 points on the fine grid, 7 on the coarse one (every 4th), same width. The two rows
// are separate computations; green = the influence of the left edge has reached the point.
// Step 0: both rows. Step 1: one sweep, with an arrow for how far it goes. Step 2: 6 sweeps, the coarse row is crossed.
// Step 3: 24 sweeps, the fine row too. Step 4: the correction, dashed lines from each coarse point to its value.
// Step 5: filled in between the coarse points, for the fine grid.
const clk = useClicks('OvWhyMG')
const s = computed(() => clk.value)

const N = 25, M = 7, R = (N - 1) / (M - 1), X0 = 20, DX = 51
const fx = (j) => X0 + j * DX, cx = (J) => fx(J * R)
const YF = 110, YC = 250, BASE = 620
// Middle row of c1.E in OvCalcMGcycle.vue (the coarse result of the first cycle), printed from that code.
const E = [0, 61.21, 40.89, 24.07, 13.16, 5.77, 0]
const H = 3
const fine = Array.from({ length: N }, (_, j) => {
  const J = Math.min(Math.floor(j / R), M - 2), f = j / R - J
  return (1 - f) * E[J] + f * E[J + 1]
})
const inner = (n) => (n - 2) ** 2

const sweeps = computed(() => ([0, 1, M - 1][s.value] ?? N - 1))
const FAST = 90, SLOW = 260   // ms per sweep: sweeps 2 to 6 one by one, the other 18 faster
// Only a point that is reached waits for its turn; going back, all points past the new sweep clear at once.
const delay = (j) => {
  if (j > sweeps.value) return 0
  if (s.value === 2) return Math.max(0, j - 1) * SLOW
  return s.value === 3 ? Math.max(0, j - M + 1) * FAST : 0
}
const reach = (n) => Math.min(sweeps.value, n - 1)
const cells = (n) => (sweeps.value === 0 ? `${n - 1} cells across` : `${reach(n)} of ${n - 1} cells after ${reach(n)} sweep${reach(n) > 1 ? 's' : ''}`)
const hops = [{ y: YF, x: fx(1), text: 'one sweep: 1 fine cell' }, { y: YC, x: cx(1), text: 'one sweep: 4 fine cells' }]
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 0 1266 680" width="1266" height="680">
    <defs>
      <marker id="ov-why-arrow" markerWidth="12" markerHeight="12" refX="9" refY="5" orient="auto" markerUnits="userSpaceOnUse">
        <path d="M0 0L10 5L0 10z" fill="#333333" />
      </marker>
    </defs>
    <circle :cx="fx(0)" cy="16" r="9" class="key" />
    <text x="42" y="24" class="cap">the 100 degrees at the left edge have reached this point</text>
    <g v-for="r in [{ k: 'f', n: N, y: YF, ty: YF - 34, x: fx, name: 'fine grid' }, { k: 'c', n: M, y: YC, ty: YC - 34, x: cx, name: 'coarse grid' }]" :key="r.k">
      <text x="0" :y="r.ty" class="hd">{{ r.name }}, {{ r.n }} x {{ r.n }}</text>
      <text x="330" :y="r.ty" class="cap">{{ inner(r.n) }} points to compute per sweep</text>
      <text x="1262" :y="r.ty" text-anchor="end" class="em">{{ cells(r.n) }}</text>
      <line :x1="fx(0)" :y1="r.y" :x2="fx(N - 1)" :y2="r.y" class="rail" />
      <circle v-for="j in r.n" :key="j" :cx="r.x(j - 1)" :cy="r.y" r="13" class="pt" :class="{ on: j - 1 <= sweeps }"
        :style="{ transitionDelay: delay(j - 1) + 'ms' }" />
    </g>

    <g class="fade" :style="{ opacity: s >= 1 && s <= 3 ? 1 : 0 }">
      <path v-for="a in hops" :key="a.y" :d="`M${fx(0)} ${a.y + 18}v22H${a.x}v-18`" class="hop" marker-end="url(#ov-why-arrow)" />
      <text v-for="a in hops" :key="'t' + a.y" :x="a.x + 18" :y="a.y + 46" class="cap">{{ a.text }}</text>
    </g>

    <g class="fade" :style="{ opacity: s >= 4 ? 1 : 0 }">
      <line v-for="(e, J) in E" :key="'d' + J" :x1="cx(J)" :y1="YC + 13" :x2="cx(J)" :y2="BASE - e * H - 13" class="same" />
      <text x="0" y="664" class="hd">correction from the coarse grid, in degrees</text>
      <line :x1="fx(0)" :y1="BASE" :x2="fx(N - 1)" :y2="BASE" class="rail" />
      <g v-for="(e, J) in E" :key="'e' + J">
        <line :x1="cx(J)" :y1="BASE" :x2="cx(J)" :y2="BASE - e * H" class="stem" />
        <text v-if="J > 0 && J < M - 1" :x="cx(J) + 18" :y="BASE - e * H - 14" class="num">+{{ Math.round(e) }}</text>
      </g>
    </g>
    <g class="fade" :style="{ opacity: s >= 5 ? 1 : 0 }">
      <circle v-for="(v, j) in fine" :key="'v' + j" :cx="fx(j)" :cy="BASE - v * H" r="8" class="fill" />
    </g>
    <g class="fade" :style="{ opacity: s >= 4 ? 1 : 0 }">
      <circle v-for="(e, J) in E" :key="'c' + J" :cx="cx(J)" :cy="BASE - e * H" r="13" class="pt on" />
    </g>
    <text x="1262" y="664" text-anchor="end" class="em fade" :style="{ opacity: s >= 5 ? 1 : 0 }">added to all 25 fine points</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 26px; font-weight: 600; fill: var(--tb-teal); }
.num { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.rail { stroke: #aeacac; stroke-width: 3; }
.same { stroke: #1a1a1a; stroke-width: 2; stroke-dasharray: 6 5; }
.hop { fill: none; stroke: #333333; stroke-width: 2; }
.key { fill: var(--tb-teal); stroke: #1a1a1a; stroke-width: 2; }
.stem { stroke: #1a1a1a; stroke-width: 2; }
.pt { fill: #ffffff; stroke: #1a1a1a; stroke-width: 2; transition: fill .2s var(--mo-ease); }
.pt.on { fill: var(--tb-teal); }
.fill { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 1.5; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
