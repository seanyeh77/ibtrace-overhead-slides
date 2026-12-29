<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: why MG goes to a coarser grid and back. The middle row of the plate that the next
// slide (OvCalcMGcycle) solves: 25 points on the fine grid, 7 on the coarse one, same width:
// the dashed lines join each coarse point to the fine point at the same place (every 4th).
// Step 0: both rows. Step 1: 6 sweeps, one cell per sweep: the coarse row is crossed. Step 2: 18 more sweeps on the
// fine row. Step 3: the correction the coarse grid works out. Step 4: filled in between its points, on the fine grid.
const clk = useClicks('OvWhyMG')
const s = computed(() => clk.value)

const N = 25, M = 7, R = (N - 1) / (M - 1), X0 = 20, DX = 51
const fx = (j) => X0 + j * DX, cx = (J) => fx(J * R)
const YF = 100, YC = 196, BASE = 600
// Middle row of c1.E in OvCalcMGcycle.vue (the coarse result of the first cycle), printed from that code.
const E = [0, 61.21, 40.89, 24.07, 13.16, 5.77, 0]
const H = 3
const fine = Array.from({ length: N }, (_, j) => {
  const J = Math.min(Math.floor(j / R), M - 2), f = j / R - J
  return (1 - f) * E[J] + f * E[J + 1]
})
const inner = (n) => (n - 2) ** 2

const sweeps = computed(() => (s.value >= 2 ? N - 1 : s.value >= 1 ? M - 1 : 0))
const FAST = 90, SLOW = 260   // ms per sweep: 6 sweeps one by one, the other 18 faster
// Only a point that is reached waits for its turn; going back, all points past the new sweep clear at once.
const delay = (j, row) => {
  if (j > sweeps.value) return 0
  if (row === 'c') return s.value >= 1 ? j * SLOW : 0
  if (s.value === 1) return j * SLOW
  return s.value === 2 && j > M - 1 ? (j - M + 1) * FAST : 0
}
const reach = (n) => Math.min(sweeps.value, n - 1)
const cells = (n) => (sweeps.value === 0 ? `${n - 1} cells across` : `${reach(n)} of ${n - 1} cells after ${reach(n)} sweeps`)
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 0 1266 660" width="1266" height="660">
    <line v-for="J in M" :key="'g' + J" :x1="cx(J - 1)" :y1="YF" :x2="cx(J - 1)" :y2="YC" class="same" />
    <g v-for="r in [{ k: 'f', n: N, y: YF, ty: YF - 34, x: fx, name: 'fine grid' }, { k: 'c', n: M, y: YC, ty: YC + 48, x: cx, name: 'coarse grid' }]" :key="r.k">
      <text x="0" :y="r.ty" class="hd">{{ r.name }}, {{ r.n }} x {{ r.n }}</text>
      <text x="330" :y="r.ty" class="cap">{{ inner(r.n) }} points to compute per sweep</text>
      <text x="1262" :y="r.ty" text-anchor="end" class="em">{{ cells(r.n) }}</text>
      <line :x1="fx(0)" :y1="r.y" :x2="fx(N - 1)" :y2="r.y" class="rail" />
      <circle v-for="j in r.n" :key="j" :cx="r.x(j - 1)" :cy="r.y" r="13" class="pt" :class="{ on: j - 1 <= sweeps }"
        :style="{ transitionDelay: delay(j - 1, r.k) + 'ms' }" />
    </g>

    <g class="fade" :style="{ opacity: s >= 3 ? 1 : 0 }">
      <text x="0" y="356" class="hd">correction from the coarse grid, in degrees</text>
      <line :x1="fx(0)" :y1="BASE" :x2="fx(N - 1)" :y2="BASE" class="rail" />
      <g v-for="(e, J) in E" :key="'e' + J">
        <line :x1="cx(J)" :y1="BASE" :x2="cx(J)" :y2="BASE - e * H" class="stem" />
        <text v-if="J > 0 && J < M - 1" :x="cx(J) + 18" :y="BASE - e * H - 14" class="num">+{{ Math.round(e) }}</text>
      </g>
    </g>
    <g class="fade" :style="{ opacity: s >= 4 ? 1 : 0 }">
      <circle v-for="(v, j) in fine" :key="'v' + j" :cx="fx(j)" :cy="BASE - v * H" r="8" class="fill" />
    </g>
    <g class="fade" :style="{ opacity: s >= 3 ? 1 : 0 }">
      <circle v-for="(e, J) in E" :key="'c' + J" :cx="cx(J)" :cy="BASE - e * H" r="13" class="pt on" />
    </g>
    <text x="1262" y="356" text-anchor="end" class="em fade" :style="{ opacity: s >= 4 ? 1 : 0 }">added to all 25 fine points</text>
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
.stem { stroke: #1a1a1a; stroke-width: 2; }
.pt { fill: #ffffff; stroke: #1a1a1a; stroke-width: 2; transition: fill .2s var(--mo-ease); }
.pt.on { fill: var(--tb-teal); }
.fill { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 1.5; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
