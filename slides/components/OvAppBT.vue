<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs: NPB BT on one slide, computation and communication, illustration only.
// Source: NPB 2 report NAS-95-020, sections 1 and 2.3.4, and NPB 3.4.3 BT/make_set.f90: with p x p ranks every
// direction is cut into p parts, and rank (i, j) owns cell (i + c, j - c, c) for c = 0 .. p-1 (all mod p).
// Drawn: p = 3, so 9 ranks and 27 cells, 3 per rank; the cube is opened into 3 slices, front to back.
// Step 0: the cube, its grid points and 9 empty rank containers. 1: the slices open, each cell gets its rank.
// 2, 3, 4: the solve along x, y, z; it moves through 3 stages, and every stage has one cell of every rank.
// 5: contrast, a layout where each rank owns a whole x row: along y only 3 of the 9 ranks compute at a time.
const P = 3, IDX = [0, 1, 2], STAGE_MS = 850
const clk = useClicks('OvAppBT')
const s = computed(() => clk.value)
const contrast = computed(() => s.value >= 5)

// stage 0..2 plays only when going forward; going back shows the last stage at once
const stage = ref(P - 1)
let timers = []
const stop = () => { timers.forEach(clearTimeout); timers = [] }
watch(s, (n, o) => {
  stop()
  stage.value = P - 1
  if (n !== o + 1 || n < 2) return
  stage.value = 0
  for (const t of [1, 2]) timers.push(setTimeout(() => { stage.value = t }, t * STAGE_MS))
}, { flush: 'sync' })
onBeforeUnmount(stop)
const busy = computed(() => (s.value >= 2 && stage.value < P - 1 ? '' : undefined))

const owner = (x, y, z) => (contrast.value ? y + P * z : ((x - z + P) % P) + P * ((y + z) % P))
const axis = computed(() => (s.value === 3 || s.value >= 5 ? 'y' : s.value === 4 ? 'z' : 'x'))
const cells = []
for (const z of IDX) for (const y of IDX) for (const x of IDX) cells.push({ x, y, z })
const state = (c) => (s.value < 2 ? '' : c[axis.value] === stage.value ? 'now' : c[axis.value] < stage.value ? 'done' : '')

// cube on the left: slice z at base + z * offset; the offset is small while the cube is closed
const C = 74, S = P * C, BX = 62, BY = 176
const off = computed(() => (s.value === 0 ? { x: 38, y: -38 } : { x: S + 30, y: -40 }))
const back = [...IDX].reverse()               // draw back to front
const DOT = [14, C - 14]
const bounds = [0, 1]                          // the two borders between three cells in a row
const showArrow = (a, t) => ({ opacity: s.value >= 2 && axis.value === a && stage.value > t ? 1 : 0 })

// rank containers on the right, one slot per owned cell
const RX = 846, RW = 132, RH = 112, RG = 12, RY = 60
const boxes = Array.from({ length: P * P }, (_, r) => ({ r, x: RX + (r % P) * (RW + RG), y: RY + Math.floor(r / P) * (RH + RG) }))
const owned = computed(() => boxes.map(({ r }) => cells.filter((c) => owner(c.x, c.y, c.z) === r)))
const active = computed(() => owned.value.filter((l) => l.some((c) => state(c) === 'now')).length)
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 -2 1268 584" width="1268" height="584" :data-busy="busy">
    <defs>
      <marker id="ovbt-arw" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="3.6" markerHeight="3.6" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="var(--tb-teal)" />
      </marker>
      <marker id="ovbt-ax" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="#333333" />
      </marker>
    </defs>

    <text x="0" y="26" class="lab">the space, cut in x, y and z</text>
    <g v-for="z in back" :key="'s' + z" class="mv" :style="{ transform: `translate(${BX + z * off.x}px, ${BY + z * off.y}px)` }">
      <g v-for="c in cells.filter((k) => k.z === z)" :key="c.x + '' + c.y" :transform="`translate(${c.x * C} ${c.y * C})`">
        <rect :width="C" :height="C" class="cell" :class="state(c)" />
        <template v-for="a in DOT" :key="a"><circle v-for="b in DOT" :key="b" :cx="a" :cy="b" r="4.5" class="pt" /></template>
        <text :x="C / 2" :y="C / 2 + 9" text-anchor="middle" class="lab fade" :style="{ opacity: s >= 1 ? 1 : 0 }">{{ owner(c.x, c.y, c.z) }}</text>
        <rect x="3" y="3" :width="C - 6" :height="C - 6" class="mine fade" :style="{ opacity: s >= 1 && owner(c.x, c.y, c.z) === 0 ? 1 : 0 }" />
      </g>
      <template v-for="t in bounds" :key="'b' + t">
        <path v-for="i in IDX" :key="'x' + i" :d="`M${(t + 1) * C - 16} ${(i + 0.5) * C}h30`" class="big fade" marker-end="url(#ovbt-arw)" :style="showArrow('x', t)" />
        <path v-for="i in IDX" :key="'y' + i" :d="`M${(i + 0.5) * C} ${(t + 1) * C - 16}v30`" class="big fade" marker-end="url(#ovbt-arw)" :style="showArrow('y', t)" />
      </template>
    </g>
    <path v-for="t in bounds" :key="'z' + t" :d="`M${BX + t * (S + 30) + S - 10} ${BY - t * 40 + S / 2 - 4}l46 -8`" class="big fade" marker-end="url(#ovbt-arw)" :style="showArrow('z', t)" />

    <!-- axes -->
    <path :d="`M${BX} ${BY + S + 26}h${S}`" class="ax" marker-end="url(#ovbt-ax)" />
    <text :x="BX + S / 2" :y="BY + S + 58" text-anchor="middle" class="lab axl" :class="{ on: s >= 2 && axis === 'x' }">x</text>
    <path :d="`M${BX - 24} ${BY}v${S}`" class="ax" marker-end="url(#ovbt-ax)" />
    <text :x="BX - 48" :y="BY + S / 2 + 8" text-anchor="middle" class="lab axl" :class="{ on: s >= 2 && axis === 'y' }">y</text>
    <path :d="`M${BX + S + 26} ${BY + S + 8}L${BX + S + 102} ${BY + S - 68}`" class="ax fade" marker-end="url(#ovbt-ax)" :style="{ opacity: s === 0 ? 1 : 0 }" />
    <text :x="BX + S + 88" :y="BY + S - 10" class="lab fade" :style="{ opacity: s === 0 ? 1 : 0 }">z</text>
    <path :d="`M${BX + S + 30} ${BY + S + 26}L${BX + 3 * S + 60} ${BY + S - 50}`" class="ax fade" marker-end="url(#ovbt-ax)" :style="{ opacity: s >= 1 ? 1 : 0 }" />
    <text :x="BX + 2 * S + 60" :y="BY + S + 28" class="lab axl fade" :class="{ on: s === 4 }" :style="{ opacity: s >= 1 ? 1 : 0 }">z, front to back</text>

    <!-- rank containers -->
    <text :x="RX" y="26" class="lab">9 ranks</text>
    <g v-for="b in boxes" :key="b.r" :transform="`translate(${b.x} ${b.y})`">
      <rect :width="RW" :height="RH" class="box" :class="{ first: b.r === 0 && s >= 1 }" />
      <text x="12" y="34" class="lab">rank {{ b.r }}</text>
      <rect v-for="i in IDX" :key="i" :x="12 + (i * (RW - 24 + 9)) / 3" y="56" width="30" height="40" class="slot"
        :class="s >= 1 ? ['has', state(owned[b.r][i])] : []" />
    </g>
    <text :x="RX" :y="RY + 3 * (RH + RG) + 36" class="em fade" :style="{ opacity: s >= 2 ? 1 : 0 }">computing: {{ active }} of 9 ranks</text>

    <!-- legend -->
    <g transform="translate(0 548)">
      <circle cx="14" cy="8" r="4.5" class="pt" /><text x="30" y="17" class="cap">grid point</text>
      <g class="fade" :style="{ opacity: s >= 1 ? 1 : 0 }">
        <rect x="190" y="-4" width="26" height="26" class="cell" /><text x="228" y="17" class="cap">cell and its rank</text>
        <rect x="452" y="-4" width="26" height="26" class="mine" /><text x="490" y="17" class="cap">cells of rank 0</text>
      </g>
      <g class="fade" :style="{ opacity: s >= 2 ? 1 : 0 }">
        <rect x="690" y="-4" width="26" height="26" class="cell now" /><text x="728" y="17" class="cap">computing</text>
        <rect x="880" y="-4" width="26" height="26" class="cell done" /><text x="918" y="17" class="cap">done</text>
        <path d="M1010 9h44" class="big" marker-end="url(#ovbt-arw)" /><text x="1070" y="17" class="cap">send cell face</text>
      </g>
    </g>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.axl { transition: fill var(--mo-fade) var(--mo-ease); }
.axl.on { fill: var(--tb-teal); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.cell, .slot { stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.cell { fill: #ffffff; }
.slot { fill: transparent; stroke-dasharray: 4 4; }
.slot.has { fill: #ffffff; stroke-dasharray: none; }
.cell.done, .slot.has.done { fill: #d9f7e4; }
.cell.now, .slot.has.now { fill: #6eea9e; }
.box { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: stroke var(--mo-fade) var(--mo-ease); }
.box.first { stroke: var(--tb-teal); stroke-width: 4; }
.mine { fill: none; stroke: var(--tb-teal); stroke-width: 4; }
.pt { fill: #aeacac; }
.ax { fill: none; stroke: #333333; stroke-width: 2; }
.big { fill: none; stroke: var(--tb-teal); stroke-width: 6; }
.mv { transition: transform var(--mo-move) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
