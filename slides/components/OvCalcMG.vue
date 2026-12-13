<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: what MG computes, illustration with a made-up 1-D error curve.
// MG solves the 3-D Poisson equation with a multigrid V-cycle (NPB 2 report NAS-95-020 §1, §2.3.2).
// The picture is the textbook idea of multigrid: smoothing on a fine grid removes the rough part of
// the error quickly; the smooth part is cheap to remove on a coarse grid; the correction goes back.
// Step 0: error with rough and smooth parts. Step 1: after smoothing. Step 2: coarse grid.
// Step 3: correction added back.
const clk = useClicks('OvCalcMG')
const s = computed(() => clk.value)
const N = 32, X0 = 160, DX = 32, Y0 = 290, A = 170
const t = (i) => i / N
const err = (i, k) => {
  const sm = Math.sin(Math.PI * t(i)), ro = Math.sin(13 * Math.PI * t(i))
  if (k === 0) return 0.75 * sm + 0.3 * ro
  if (k === 1 || k === 2) return 0.75 * sm
  return 0.08 * sm
}
const pts = Array.from({ length: N + 1 }, (_, i) => i)
const fy = (i) => Y0 - A * err(i, Math.min(s.value, 3))
const fine = computed(() => `path('M ${pts.map((i) => `${X0 + i * DX} ${fy(i)}`).join(' L ')}')`)
const coarse = [0, 8, 16, 24, 32]
const cy = (i) => Y0 - A * (s.value >= 2 ? 0.08 : 0.75) * Math.sin(Math.PI * t(i))
const coarsePath = computed(() => `path('M ${coarse.map((i) => `${X0 + i * DX} ${cy(i)}`).join(' L ')}')`)
const fineOp = computed(() => (s.value === 2 ? 0.25 : 1))
const capt = ['error on the fine grid: rough part plus smooth part', 'smoothing: the rough part is gone, the smooth part stays', 'coarse grid: few points, the smooth part is cheap to remove', 'correction added back: the error is nearly zero']
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 470" width="1264" height="460">
    <text x="0" y="30" class="hd">{{ capt[Math.min(s, 3)] }}</text>
    <line :x1="X0" :x2="X0 + N * DX" :y1="Y0" :y2="Y0" class="zero" />
    <text :x="X0 - 16" :y="Y0 + 8" text-anchor="end" class="cap">error 0</text>
    <path class="ln" :style="{ d: fine, opacity: fineOp }" />
    <circle v-for="i in pts" :key="i" r="7" class="dot" :cx="X0 + i * DX" :style="{ cy: `${fy(i)}px`, opacity: fineOp }" />
    <g class="fade" :style="{ opacity: s === 2 ? 1 : 0 }">
      <path class="cln" :style="{ d: coarsePath }" />
      <circle v-for="i in coarse" :key="'c' + i" r="13" class="cdot" :cx="X0 + i * DX" :style="{ cy: `${cy(i)}px` }" />
    </g>
    <text x="160" y="440" class="cap">fine grid: {{ N + 1 }} points</text>
    <text x="1184" y="440" text-anchor="end" class="cap fade" :style="{ opacity: s === 2 ? 1 : 0 }">coarse grid: 5 points</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.zero { stroke: #333333; stroke-width: 1.5; stroke-dasharray: 6 6; }
.ln { fill: none; stroke: #aeacac; stroke-width: 3; transition: d var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.dot { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 1.5; transition: cy var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.cln { fill: none; stroke: var(--tb-teal); stroke-width: 4; transition: d var(--mo-move) var(--mo-ease) 0.3s; }
.cdot { fill: var(--tb-teal); transition: cy var(--mo-move) var(--mo-ease) 0.3s; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
