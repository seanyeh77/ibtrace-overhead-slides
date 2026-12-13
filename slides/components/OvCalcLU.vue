<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: what LU computes, illustration (2-D slice of the grid).
// LU uses SSOR to solve the block lower / block upper triangular system from an implicit
// finite-difference discretization of the 3-D Navier-Stokes equations (NPB 2 report NAS-95-020 §1);
// the point operations proceed on diagonals (§2.3.3). The picture: in a Gauss-Seidel style sweep a
// point uses the neighbours already updated in this sweep, so one diagonal must wait for the previous.
// Step 0: grid of unknowns. Step 1: one point and its neighbours. Step 2: diagonal order.
// Step 3: the second sweep in the opposite direction.
const clk = useClicks('OvCalcLU')
const s = computed(() => clk.value)
const n = 6, G = 74, X0 = 420, Y0 = 40
const px = (c) => X0 + c * G
const py = (r) => Y0 + r * G
// The point grid shares a view-transition-name with the 16-rank grid on the next slide (OvAppLU), so
// the page change morphs one into the other. An SVG child cannot be captured, so the grid sits in a
// foreignObject with its own <svg>. Named only in the main slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-lu-grid; view-transition-class: ov-shared' : ''))
const R0 = 24, BX = X0 - R0, BY = Y0 - R0, BW = (n - 1) * G + 2 * R0
const pts = []
for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) pts.push({ r, c, d: r + c })
const P = { r: 2, c: 3 }
const cls = (p) => {
  if (s.value === 1) {
    if (p.r === P.r && p.c === P.c) return 'me'
    if ((p.r === P.r && p.c === P.c - 1) || (p.r === P.r - 1 && p.c === P.c)) return 'new'
    if ((p.r === P.r && p.c === P.c + 1) || (p.r === P.r + 1 && p.c === P.c)) return 'old'
    return 'dim'
  }
  if (s.value >= 2) return 'ord'
  return ''
}
const delay = (p) => (s.value === 2 ? p.d * 160 : s.value === 3 ? (2 * n - 2 - p.d) * 160 : 0)
const label = (p) => (s.value === 2 ? p.d : s.value >= 3 ? 2 * n - 2 - p.d : '')
const capt = ['one value per grid point, all unknown', 'a point uses the neighbours already updated in this sweep', 'so one diagonal waits for the previous: a wavefront', 'then a second sweep from the opposite corner']
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 520" width="1264" height="510">
    <text x="0" y="30" class="hd">{{ capt[Math.min(s, 3)] }}</text>
    <g :transform="`translate(0, 40)`">
      <foreignObject :x="BX" :y="BY" :width="BW" :height="BW" class="vt-fo">
        <div class="vt-box" :style="vt">
          <svg :viewBox="`${BX} ${BY} ${BW} ${BW}`" :width="BW" :height="BW" class="vt-svg">
            <circle v-for="(p, i) in pts" :key="i" :cx="px(p.c)" :cy="py(p.r)" :r="R0" class="pt" :class="cls(p)" :style="{ transitionDelay: `${delay(p)}ms` }" />
            <text v-for="(p, i) in pts" :key="'t' + i" :x="px(p.c)" :y="py(p.r) + 9" text-anchor="middle" class="num" :style="{ transitionDelay: `${delay(p)}ms`, opacity: s >= 2 ? 1 : 0 }">{{ label(p) }}</text>
          </svg>
        </div>
      </foreignObject>
      <g class="fade" :style="{ opacity: s === 1 ? 1 : 0 }">
        <circle cx="940" cy="60" r="16" class="pt me" /><text x="970" y="69" class="cap">the point being updated</text>
        <circle cx="940" cy="110" r="16" class="pt new" /><text x="970" y="119" class="cap">new value, this sweep</text>
        <circle cx="940" cy="160" r="16" class="pt old" /><text x="970" y="169" class="cap">old value</text>
      </g>
    </g>
    <text x="1254" y="470" text-anchor="end" class="cap fade" :style="{ opacity: s >= 2 ? 1 : 0 }">number = order of the update</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.num { font-size: 24px; fill: var(--tb-ink); transition: opacity var(--mo-fade) var(--mo-ease); }
.pt { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.pt.dim { opacity: 0.35; }
.pt.me { fill: var(--tb-teal); }
.pt.new { fill: #6eea9e; }
.pt.old { fill: #ffffff; }
.pt.ord { fill: #adf0c7; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
