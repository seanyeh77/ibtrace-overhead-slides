<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: what NPB MG computes, illustration only (no measured values). One 2-D slice.
// Every operation in mg3P() of NPB 3.4.3 mg.f90 (rprj3, psinv, resid, interp) reads a point's surroundings;
// one V-cycle goes from the finest grid down to the coarsest and back up.
// Same five grids at the same places as OvAppMG (next slide), without the ranks.
// Step 0: one point of the fine grid and the points it reads. 1: 4 x 4 points. 2: 2 x 2 points. 3: back up.
const clk = useClicks('OvCalcMG')
const s = computed(() => clk.value)

const W = 230, PITCH = 258, Y = [32, 256, 480]
const map = (n) => {
  const at = (i) => ((i + 0.5) * W) / n, me = n / 2 - 1
  const pts = []
  for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) {
    const d = Math.max(Math.abs(r - me), Math.abs(c - me))
    pts.push({ x: at(c), y: at(r), kind: d === 0 ? 'me' : d === 1 ? 'near' : '' })
  }
  const lines = Array.from({ length: n }, (_, i) => `M${at(0)} ${at(i)}H${at(n - 1)}M${at(i)} ${at(0)}V${at(n - 1)}`)
  return { pts, lines }
}
const stops = [[8, 0, 0], [4, 1, 1], [2, 2, 2], [4, 1, 3], [8, 0, 3]].map(([n, level, at], i) => ({ n, at, x: i * PITCH, y: Y[level], ...map(n) }))
const arrows = stops.slice(1).map((b, i) => {
  const a = stops[i]
  const d = b.y > a.y
    ? `M${a.x + W / 2} ${a.y + W + 10}V${b.y + W / 2}H${b.x - 16}`
    : `M${a.x + W + 26} ${a.y + W / 2}H${b.x + W / 2}V${b.y + W + 10}`
  return { d, at: b.at }
})

// The first grid shares a view-transition-name with the first map on the next slide (OvAppMG).
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-mg-grid; view-transition-class: ov-shared' : ''))
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 0 1266 730" width="1266" height="730">
    <defs>
      <marker id="ov-mgc-arrow" markerWidth="12" markerHeight="12" refX="9" refY="5" orient="auto" markerUnits="userSpaceOnUse">
        <path d="M0 0L10 5L0 10z" fill="#333333" />
      </marker>
    </defs>
    <path v-for="(a, i) in arrows" :key="'a' + i" :d="a.d" class="arrow fade" marker-end="url(#ov-mgc-arrow)" :style="{ opacity: s >= a.at ? 1 : 0 }" />
    <template v-for="(m, i) in stops" :key="i">
      <text :x="m.x + W / 2" :y="m.y - 10" text-anchor="middle" class="lab">{{ m.n }} x {{ m.n }} points</text>
      <rect :x="m.x" :y="m.y" :width="W" :height="W" class="slot fade" :style="{ opacity: s >= m.at ? 0 : 1 }" />
      <foreignObject :x="m.x" :y="m.y" :width="W" :height="W" class="vt-fo fade" :style="{ opacity: s >= m.at ? 1 : 0 }">
        <div class="vt-box" :style="i === 0 ? vt : ''">
          <svg :viewBox="`0 0 ${W} ${W}`" :width="W" :height="W" class="vt-svg">
            <rect x="0" y="0" :width="W" :height="W" class="plate" />
            <path v-for="(d, k) in m.lines" :key="'l' + k" :d="d" class="mesh" />
            <circle v-for="(p, k) in m.pts" :key="'p' + k" :cx="p.x" :cy="p.y" r="9" class="pt" :class="p.kind" />
          </svg>
        </div>
      </foreignObject>
    </template>
    <circle cx="12" cy="634" r="9" class="pt me" />
    <text x="34" y="642" class="lab">point being computed</text>
    <circle cx="12" cy="678" r="9" class="pt near" />
    <text x="34" y="686" class="lab">points it reads</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.arrow { fill: none; stroke: #333333; stroke-width: 2; }
.slot { fill: none; stroke: #aeacac; stroke-width: 1.5; stroke-dasharray: 6 6; }
.plate { fill: #ffffff; stroke: #aeacac; stroke-width: 1.5; }
.mesh { fill: none; stroke: #aeacac; stroke-width: 1.5; }
.pt { fill: #ffffff; stroke: #1a1a1a; stroke-width: 1.5; }
.pt.near { fill: #adf0c7; }
.pt.me { fill: var(--tb-teal); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
