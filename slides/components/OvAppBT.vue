<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: NPB BT, illustration only (2-D slice of the 3-D grid, 3 ranks).
// Source: NPB 2 report, NAS-95-020 §2.3.4: solves block-tridiagonal systems (5x5 blocks) first
// in x, then y, then z, with a multi-partition scheme: each processor owns several cells,
// spread so that every line solve has work for every processor; a cell's data is sent only
// after its part is solved, so "the granularity of communications is kept large and fewer
// messages are sent".
// Step 0: cells and owners. Step 1: solve along x. Step 2: along y. Step 3: few, large messages.
const clk = useClicks('OvAppBT')
const s = computed(() => clk.value)

const C = 140, G = 40, X0 = 420, Y0 = 50
const cx = (j) => X0 + j * (C + G)
const cy = (i) => Y0 + i * (C + G)
// The 9-cell slice shares a view-transition-name with the grid slice on the previous slide (OvCalcBT),
// so the page change morphs one into the other; owners and arrows ride along. Named only in the main
// slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-bt-grid; view-transition-class: ov-shared' : ''))
const GW = 3 * C + 2 * G
const cells = []
for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) cells.push({ i, j, r: (j - i + 3) % 3 })
const xArrows = [], yArrows = []
for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) xArrows.push({ x1: cx(j) + C + 4, y: cy(i) + C / 2, x2: cx(j + 1) - 6, d: j })
for (let j = 0; j < 3; j++) for (let i = 0; i < 2; i++) yArrows.push({ x: cx(j) + C / 2, y1: cy(i) + C + 4, y2: cy(i + 1) - 6, d: i })
const cellCls = (c) => (s.value === 1 || s.value === 2 ? 'act' : '')
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 600" width="1264" height="590">
    <defs>
      <marker id="ovbt-arw" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="2.4" markerHeight="2.4" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="var(--tb-teal)" />
      </marker>
    </defs>
    <text x="0" y="60" class="lab">one slice of the grid,</text>
    <text x="0" y="92" class="lab">3 ranks, 9 cells</text>
    <foreignObject :x="X0" :y="Y0" :width="GW" :height="GW" class="vt-fo">
      <div class="vt-box" :style="vt">
        <svg :viewBox="`${X0} ${Y0} ${GW} ${GW}`" :width="GW" :height="GW" class="vt-svg">
          <g v-for="(c, k) in cells" :key="k">
            <rect :x="cx(c.j)" :y="cy(c.i)" :width="C" :height="C" class="cell" :class="cellCls(c)" />
            <text :x="cx(c.j) + C / 2" :y="cy(c.i) + C / 2 + 10" text-anchor="middle" class="own">rank {{ c.r }}</text>
          </g>
          <g class="fade" :style="{ opacity: s === 1 || s >= 3 ? 1 : 0 }">
            <line v-for="(a, k) in xArrows" :key="'x' + k" :x1="a.x1" :x2="a.x2" :y1="a.y" :y2="a.y" class="big" marker-end="url(#ovbt-arw)" />
          </g>
          <g class="fade" :style="{ opacity: s === 2 || s >= 3 ? 1 : 0 }">
            <line v-for="(a, k) in yArrows" :key="'y' + k" :x1="a.x" :x2="a.x" :y1="a.y1" :y2="a.y2" class="big" marker-end="url(#ovbt-arw)" />
          </g>
        </svg>
      </div>
    </foreignObject>
    <text x="1254" y="60" text-anchor="end" class="cap fade" :style="{ opacity: s === 1 ? 1 : 0 }">solve along x</text>
    <text x="1254" y="60" text-anchor="end" class="cap fade" :style="{ opacity: s === 2 ? 1 : 0 }">solve along y</text>
    <text x="1254" y="60" text-anchor="end" class="cap fade" :style="{ opacity: s >= 3 ? 1 : 0 }">then z, every time step</text>
    <text x="1254" y="92" text-anchor="end" class="cap fade" :style="{ opacity: s === 1 || s === 2 ? 1 : 0 }">every row has all 3 ranks</text>
    <text x="1254" y="460" text-anchor="end" class="cap fade" :style="{ opacity: s >= 3 ? 1 : 0 }">each message:</text>
    <text x="1254" y="492" text-anchor="end" class="em fade" :style="{ opacity: s >= 3 ? 1 : 0 }">a whole cell face</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.own { font-size: 26px; fill: var(--tb-ink); }
.cell { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.cell.act { fill: #6eea9e; }
.big { stroke: var(--tb-teal); stroke-width: 12; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
