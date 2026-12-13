<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: NPB MG, illustration only (no measured values).
// Source: https://www.nas.nasa.gov/software/npb.html ("Multi-Grid on a sequence of meshes,
// long- and short-distance communication, memory intensive"); NPB 2 report, NAS-95-020 §2.3.2
// (grid successively halved over a power-of-two number of processors).
// Step 0: the V-cycle. Step 1: fine level, neighbour exchange. Step 2: coarse level, drawn
// with farther partners (the NPB page names long- and short-distance communication). Step 3: back up to the fine grid.
const clk = useClicks('OvAppMG')
const s = computed(() => clk.value)

const V = [[120, 60], [290, 120], [460, 180], [630, 240], [800, 180], [970, 120], [1140, 60]]
const vpath = 'M' + V.map((p) => p.join(' ')).join(' L')
const mk = computed(() => (s.value >= 3 ? V[6] : s.value >= 2 ? V[3] : V[0]))
const done = computed(() => (s.value >= 3 ? 1 : s.value >= 2 ? 0.5 : 0))

const T = 64, G = 14, X0 = 490, Y0 = 310
const tx = (c) => X0 + c * (T + G)
const ty = (r) => Y0 + r * (T + G)
// The 16-rank grid shares a view-transition-name with the fine grid on the previous slide
// (OvCalcMGcycle), so the page change morphs one into the other; the exchange lines and far arcs ride
// along (drawn outside the box where needed). Named only in the main slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-mg-grid; view-transition-class: ov-shared' : ''))
const GW = 4 * T + 3 * G
const tiles = []
for (let r = 0; r < 4; r++) for (let c = 0; c < 4; c++) tiles.push({ r, c })
const short = []
for (let r = 0; r < 4; r++) for (let c = 0; c < 3; c++) short.push([tx(c) + T, ty(r) + T / 2, tx(c + 1), ty(r) + T / 2])
for (let c = 0; c < 4; c++) for (let r = 0; r < 3; r++) short.push([tx(c) + T / 2, ty(r) + T, tx(c) + T / 2, ty(r + 1)])
const long = [
  `M ${tx(0) + T / 2} ${ty(0)} Q ${tx(1) + T / 2} ${ty(0) - 70} ${tx(2) + T / 2} ${ty(0)}`,
  `M ${tx(1) + T / 2} ${ty(3) + T} Q ${tx(2) + T / 2} ${ty(3) + T + 70} ${tx(3) + T / 2} ${ty(3) + T}`,
  `M ${tx(0)} ${ty(0) + T / 2} Q ${tx(0) - 70} ${ty(1) + T / 2} ${tx(0)} ${ty(2) + T / 2}`,
  `M ${tx(3) + T} ${ty(1) + T / 2} Q ${tx(3) + T + 70} ${ty(2) + T / 2} ${tx(3) + T} ${ty(3) + T / 2}`,
]
const farEnds = [
  [tx(0) + T / 2, ty(0)], [tx(2) + T / 2, ty(0)], [tx(1) + T / 2, ty(3) + T], [tx(3) + T / 2, ty(3) + T],
  [tx(0), ty(0) + T / 2], [tx(0), ty(2) + T / 2], [tx(3) + T, ty(1) + T / 2], [tx(3) + T, ty(3) + T / 2],
]
const tileCls = (t) => {
  if (s.value >= 1) return 'act'
  return ''
}
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 640" width="1264" height="630">
    <text x="0" y="66" class="lab">finest grid</text>
    <text x="0" y="246" class="lab">coarsest grid</text>
    <path :d="vpath" class="vpath" />
    <path :d="vpath" class="vdone" pathLength="1" :style="{ strokeDashoffset: 1 - done }" />
    <g v-for="(p, i) in V" :key="i">
      <circle :cx="p[0]" :cy="p[1]" r="9" class="vpt" />
    </g>
    <circle r="16" class="mk" :style="{ transform: `translate(${mk[0]}px, ${mk[1]}px)` }" />
    <text x="290" y="70" class="cap" text-anchor="middle">restrict</text>
    <text x="970" y="70" class="cap" text-anchor="middle">interpolate</text>

    <text x="0" :y="Y0 + 40" class="lab">16 ranks</text>
    <foreignObject :x="X0" :y="Y0" :width="GW" :height="GW" class="vt-fo">
      <div class="vt-box" :style="vt">
        <svg :viewBox="`${X0} ${Y0} ${GW} ${GW}`" :width="GW" :height="GW" class="vt-svg">
          <rect v-for="(t, i) in tiles" :key="'t' + i" :x="tx(t.c)" :y="ty(t.r)" :width="T" :height="T" class="tile" :class="tileCls(t)" />
          <g :style="{ opacity: s === 1 || s >= 3 ? 1 : 0 }" class="fade">
            <line v-for="(l, i) in short" :key="'s' + i" :x1="l[0]" :y1="l[1]" :x2="l[2]" :y2="l[3]" class="xch" />
          </g>
          <g :style="{ opacity: s === 2 ? 1 : 0 }" class="fade">
            <path v-for="(d, i) in long" :key="'l' + i" :d="d" class="far" />
            <circle v-for="(e, i) in farEnds" :key="'e' + i" :cx="e[0]" :cy="e[1]" r="8" class="farend" />
          </g>
        </svg>
      </div>
    </foreignObject>
    <text x="1254" :y="Y0 + 40" text-anchor="end" class="cap fade" :style="{ opacity: s === 1 || s >= 3 ? 1 : 0 }">fine level: neighbours</text>
    <text x="1254" :y="Y0 + 40" text-anchor="end" class="cap fade" :style="{ opacity: s === 2 ? 1 : 0 }">coarse level: farther partners</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.vpath { fill: none; stroke: #aeacac; stroke-width: 6; stroke-linejoin: round; }
.vdone { fill: none; stroke: var(--tb-teal); stroke-width: 6; stroke-linejoin: round; stroke-dasharray: 1 1;
  transition: stroke-dashoffset var(--mo-move) var(--mo-ease); }
.vpt { fill: #ffffff; stroke: #1a1a1a; stroke-width: 2; }
.mk { fill: var(--tb-teal); transition: transform var(--mo-move) var(--mo-ease); }
.tile { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.tile.act { fill: #6eea9e; }
.tile.idle { fill: #ffffff; }
.xch { stroke: var(--tb-teal); stroke-width: 5; }
.far { fill: none; stroke: var(--tb-teal); stroke-width: 4; stroke-dasharray: 10 6; }
.farend { fill: var(--tb-teal); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
