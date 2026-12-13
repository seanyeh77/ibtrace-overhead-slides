<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: what BT computes, illustration (2-D slice of the grid).
// BT solves systems from an approximately factored implicit finite-difference discretization of the
// 3-D Navier-Stokes equations: block tri-diagonal systems of 5x5 blocks, first along x, then y, then z
// (NPB 2 report NAS-95-020 §1, §2.3.4). The 5 unknowns per point are the 5 flow quantities.
// Step 0: 5 unknowns per point. Step 1: x lines, each a block tri-diagonal system. Step 2: y lines.
// Step 3: then z; one time step.
const clk = useClicks('OvCalcBT')
const s = computed(() => clk.value)
const n = 5, G = 84, X0 = 90, Y0 = 110
const px = (c) => X0 + c * G
const py = (r) => Y0 + r * G
// The grid slice shares a view-transition-name with the 9-cell slice on the next slide (OvAppBT), so
// the page change morphs one into the other. An SVG child cannot be captured, so the grid sits in a
// foreignObject with its own <svg>. Named only in the main slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-bt-grid; view-transition-class: ov-shared' : ''))
const R0 = 18, BX = X0 - R0, BY = Y0 - R0, BW = (n - 1) * G + 2 * R0
const pts = []
for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) pts.push({ r, c })
const lineOn = (p) => (s.value === 1 ? p.r === 2 : s.value === 2 ? p.c === 2 : false)
const qs = ['density', 'momentum x', 'momentum y', 'momentum z', 'energy']
const M = 5, B = 44, MX = 760, MY = 110
const band = []
for (let i = 0; i < M; i++) for (let j = 0; j < M; j++) band.push({ i, j, on: Math.abs(i - j) <= 1 })
const capt = ['each grid point has 5 unknowns', 'solve every x line on its own', 'then every y line', 'then every z line: one time step done']
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 560" width="1264" height="550">
    <text x="0" y="30" class="hd">{{ capt[Math.min(s, 3)] }}</text>
    <foreignObject :x="BX" :y="BY" :width="BW" :height="BW" class="vt-fo">
      <div class="vt-box" :style="vt">
        <svg :viewBox="`${BX} ${BY} ${BW} ${BW}`" :width="BW" :height="BW" class="vt-svg">
          <line v-for="r in n" :key="'h' + r" :x1="px(0)" :x2="px(n - 1)" :y1="py(r - 1)" :y2="py(r - 1)" class="gl" :class="{ on: s === 1 && r - 1 === 2 }" />
          <line v-for="c in n" :key="'v' + c" :x1="px(c - 1)" :x2="px(c - 1)" :y1="py(0)" :y2="py(n - 1)" class="gl" :class="{ on: s === 2 && c - 1 === 2 }" />
          <circle v-for="(p, i) in pts" :key="i" :cx="px(p.c)" :cy="py(p.r)" :r="R0" class="pt" :class="{ on: lineOn(p), me: s === 0 && p.r === 2 && p.c === 2 }" />
        </svg>
      </div>
    </foreignObject>

    <g class="fade" :style="{ opacity: s === 0 ? 1 : 0 }">
      <line :x1="px(2) + 20" :y1="py(2)" :x2="MX - 10" :y2="py(2)" class="lead" />
      <rect :x="MX" :y="py(2) - 140" width="300" height="280" class="box" />
      <text v-for="(q, k) in qs" :key="q" :x="MX + 24" :y="py(2) - 96 + k * 52" class="cap2">{{ q }}</text>
    </g>

    <g class="fade" :style="{ opacity: s === 1 || s === 2 ? 1 : 0 }">
      <text :x="MX" :y="MY - 20" class="cap">one line as a matrix</text>
      <rect v-for="(b, k) in band" :key="'b' + k" :x="MX + b.j * B" :y="MY + b.i * B" :width="B - 4" :height="B - 4" class="blk" :class="{ on: b.on }" />
      <text :x="MX" :y="MY + M * B + 40" class="cap">each filled square:</text>
      <text :x="MX" :y="MY + M * B + 72" class="em">a 5x5 block</text>
      <text :x="MX" :y="MY + M * B + 112" class="cap">a point couples only with</text>
      <text :x="MX" :y="MY + M * B + 144" class="cap">its two neighbours on the line</text>
    </g>
    <text :x="MX" y="300" class="em fade" :style="{ opacity: s >= 3 ? 1 : 0 }">x, y, z, next time step</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.cap2 { font-size: 26px; fill: var(--tb-ink); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.gl { stroke: #aeacac; stroke-width: 2; transition: stroke var(--mo-fade) var(--mo-ease), stroke-width var(--mo-fade) var(--mo-ease); }
.gl.on { stroke: var(--tb-teal); stroke-width: 8; }
.pt { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.pt.on { fill: #6eea9e; }
.pt.me { fill: var(--tb-teal); }
.lead { stroke: #333333; stroke-width: 2; stroke-dasharray: 6 6; }
.box { fill: #ffffff; stroke: #1a1a1a; stroke-width: 1.5; }
.blk { fill: #ffffff; stroke: #aeacac; stroke-width: 1.5; }
.blk.on { fill: #6eea9e; stroke: #1a1a1a; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
