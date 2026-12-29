<script setup>
import { computed, ref, watch } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: NPB BT on one slide, computation and communication, illustration only.
// Source: NPB 2 report, NAS-95-020. §1: block tri-diagonal systems of 5x5 blocks, along x, then y, then z.
// §2.3.4: multi-partition scheme: each processor owns several cells, spread so that every line solve has work
// for every processor; a cell's data is sent only after its part is solved, so "the granularity of
// communications is kept large and fewer messages are sent".
// Drawn: one 2-D slice, 3 ranks, 9 cells, 2 x 2 points each.
// Step 0: cells, owners, the 5 unknowns of a point. 1: one x line. 2: solve along x, column by column, every
// rank busy each time. 3: along y. 4: along z, from this slice to the next ones (three small slices on the right, the
// first is the big one; no arrows inside a slice); few, large messages.
const clk = useClicks('OvAppBT')
const s = computed(() => clk.value)
const fwd = ref(true)   // cells take their turn only going forward; going back they change at once
watch(s, (n, o) => { fwd.value = n > o }, { flush: 'sync' })

const C = 160, G = 48, STEP = C + G, W = 3 * C + 2 * G, PX = [36, 124], PY = [68, 126], MS = 700, LX = 680
const cells = [], pts = [], xs = [], ys = []
for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) {
  const x = j * STEP, y = i * STEP
  cells.push({ x, y, i, j, r: (j - i + 3) % 3 })
  for (let a = 0; a < 2; a++) for (let b = 0; b < 2; b++) pts.push({ x: x + PX[b], y: y + PY[a], row: 2 * i + a, col: 2 * j + b })
  if (j < 2) xs.push({ d: `M${x + C + 5} ${y + 97}h${G - 12}`, t: j })
  if (i < 2) ys.push({ d: `M${x + C / 2} ${y + C + 5}v${G - 12}`, t: i })
}
const ROW = 2, COL = 2   // the x line and the y line that are marked; they cross in the point marked at step 0
const kind = (p) => {
  if (s.value === 0) return p.row === ROW && p.col === COL ? 'me' : ''
  if (s.value === 1 || s.value === 2) return p.row === ROW ? 'on' : ''
  return s.value === 3 && p.col === COL ? 'on' : ''
}
const wait = (step, t) => (fwd.value && s.value === step ? `${t * MS}ms` : '0ms')
const cellWait = (c) => (s.value === 2 ? wait(2, c.j) : '0ms')
// Step 4: the slices along z. Same cell, next slice = next rank.
const ZC = 50, ZS = 200, ZY = 170
const slices = [0, 1, 2].map((k) => ({ k, x: LX - 14 + k * ZS, cells: cells.map((c) => ({ x: c.j * ZC, y: c.i * ZC, r: (c.r + k) % 3 })) }))
const qs = ['density', 'momentum x', 'momentum y', 'momentum z', 'energy']
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 -2 1266 584" width="1266" height="584">
    <defs>
      <marker id="ovbt-arw" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="3.6" markerHeight="3.6" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="var(--tb-teal)" />
      </marker>
    </defs>
    <rect v-for="(c, k) in cells" :key="'c' + k" :x="c.x" :y="c.y" :width="C" :height="C" class="cell" :class="{ act: s >= 2 }" :style="{ transitionDelay: cellWait(c) }" />
    <text v-for="(c, k) in cells" :key="'r' + k" :x="c.x + C / 2" :y="c.y + 34" text-anchor="middle" class="lab">rank {{ c.r }}</text>
    <path :d="`M${PX[0]} ${STEP + PY[0]}H${2 * STEP + PX[1]}`" class="line fade" :style="{ opacity: s === 1 || s === 2 ? 1 : 0 }" />
    <path :d="`M${STEP + PX[0]} ${PY[0]}V${2 * STEP + PY[1]}`" class="line fade" :style="{ opacity: s === 3 ? 1 : 0 }" />
    <circle v-for="(p, k) in pts" :key="'p' + k" :cx="p.x" :cy="p.y" r="16" class="pt" :class="kind(p)" />
    <path v-for="(a, k) in xs" :key="'x' + k" :d="a.d" class="big fade" marker-end="url(#ovbt-arw)" :style="{ opacity: s === 2 ? 1 : 0, transitionDelay: wait(2, a.t + 0.6) }" />
    <path v-for="(a, k) in ys" :key="'y' + k" :d="a.d" class="big fade" marker-end="url(#ovbt-arw)" :style="{ opacity: s === 3 ? 1 : 0, transitionDelay: wait(3, a.t + 0.6) }" />

    <g class="fade" :style="{ opacity: s === 0 ? 1 : 0 }">
      <circle :cx="LX" cy="22" r="14" class="pt me" />
      <text :x="LX + 32" y="30" class="lab">each point has 5 unknowns:</text>
      <text v-for="(q, k) in qs" :key="q" :x="LX + 32" :y="78 + k * 42" class="cap">{{ q }}</text>
    </g>
    <g class="fade" :style="{ opacity: s === 1 ? 1 : 0 }">
      <path :d="`M${LX - 16} 22h32`" class="line" />
      <text :x="LX + 32" y="30" class="lab">one x line, solved on its own</text>
      <text :x="LX + 32" y="78" class="cap">a point depends only on its</text>
      <text :x="LX + 32" y="110" class="cap">two neighbours on the line</text>
    </g>
    <g class="fade" :style="{ opacity: s >= 2 ? 1 : 0 }">
      <path :d="`M${LX - 16} 22h30`" class="big" marker-end="url(#ovbt-arw)" />
      <text :x="LX + 32" y="30" class="lab">cell done, send its face to the next</text>
    </g>
    <text :x="LX + 32" y="78" class="cap fade" :style="{ opacity: s === 2 ? 1 : 0 }">every column has all 3 ranks</text>
    <text :x="LX + 32" y="78" class="cap fade" :style="{ opacity: s === 3 ? 1 : 0 }">every row has all 3 ranks</text>
    <text :x="LX + 32" y="78" class="cap fade" :style="{ opacity: s >= 4 ? 1 : 0 }">along z, to the same cell of the next slice</text>
    <g class="fade" :style="{ opacity: s >= 4 ? 1 : 0 }">
      <g v-for="z in slices" :key="'z' + z.k" :transform="`translate(${z.x} ${ZY})`">
        <template v-for="(c, i) in z.cells" :key="i">
          <rect :x="c.x" :y="c.y" :width="ZC" :height="ZC" class="cell" :class="{ act: s >= 4 }" :style="{ transitionDelay: wait(4, z.k) }" />
          <text :x="c.x + ZC / 2" :y="c.y + ZC / 2 + 8" text-anchor="middle" class="lab">{{ c.r }}</text>
        </template>
        <text :x="1.5 * ZC" :y="3 * ZC + 34" text-anchor="middle" class="cap">slice {{ z.k + 1 }}</text>
        <path v-if="z.k < 2" :d="`M${3 * ZC + 6} ${1.5 * ZC}h${ZS - 3 * ZC - 14}`" class="big fade" marker-end="url(#ovbt-arw)" :style="{ opacity: s >= 4 ? 1 : 0, transitionDelay: wait(4, z.k + 0.6) }" />
      </g>
      <text :x="LX - 14" :y="ZY + 3 * ZC + 82" class="cap">number = rank, slice 1 is the one on the left</text>
    </g>
    <g class="fade" :style="{ opacity: s >= 4 ? 1 : 0 }">
      <text :x="LX - 14" y="530" class="cap">each message:</text>
      <text :x="LX - 14" y="568" class="em">a whole cell face</text>
    </g>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.cell { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.cell.act { fill: #adf0c7; }
.pt { fill: #ffffff; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.pt.me { fill: var(--tb-teal); }
.pt.on { fill: #6eea9e; }
.line { fill: none; stroke: var(--tb-teal); stroke-width: 8; }
.big { fill: none; stroke: var(--tb-teal); stroke-width: 6; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
