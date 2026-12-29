<script setup>
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs: NPB BT on one slide, computation and communication, illustration only.
// Source: NPB 2 report NAS-95-020, sections 1 and 2.3.4, and NPB 3.4.3 BT/make_set.f90: with p x p ranks every
// direction is cut into p parts, and rank (i, j) owns cell (i + c, j - c, c) for c = 0 .. p-1 (all mod p).
// Drawn: p = 3, so 9 ranks and 27 cells; the cube is opened into 3 slices, front to back. A round marker is a rank
// and stands on the cell it computes at that time; the schedule on the right shows who computes at each time.
// Step 0: the closed cube, the ranks at home. 1: the cube opens, every cell shows its rank; the 3 cells of rank 0
// keep a thick outline from here on, so its marker is seen to move between its own cells only.
// 2, 3, 4: the solve along x at time 1, 2, 3. 5, 6: along y and z, times 1 to 3 played in one click.
// 7: contrast, not BT: each rank owns a whole x row: along y only 3 of the 9 ranks compute at a time, the rest stay home.
const P = 3, IDX = [0, 1, 2], TIME_MS = 1000
const clk = useClicks('OvAppBT')
const s = computed(() => clk.value)
const contrast = computed(() => s.value >= 7)
const axis = computed(() => (s.value === 5 || s.value >= 7 ? 'y' : s.value === 6 ? 'z' : 'x'))

// time 0..2: one per click along x; played for the other solves, only when going forward
const played = ref(P - 1)
let timers = []
const stop = () => { timers.forEach(clearTimeout); timers = [] }
watch(s, (n, o) => {
  stop()
  played.value = P - 1
  if (n !== o + 1 || n < 5) return
  played.value = 0
  for (const t of [1, 2]) timers.push(setTimeout(() => { played.value = t }, t * TIME_MS))
}, { flush: 'sync' })
onBeforeUnmount(stop)
const now = computed(() => (s.value <= 1 ? -1 : s.value <= 4 ? s.value - 2 : played.value))
const busy = computed(() => (s.value >= 5 && played.value < P - 1 ? '' : undefined))

const owner = (c) => (contrast.value ? c.y + P * c.z : ((c.x - c.z + P) % P) + P * ((c.y + c.z) % P))
const cells = []
for (const z of IDX) for (const y of IDX) for (const x of IDX) cells.push({ x, y, z })
const state = (c) => (c[axis.value] === now.value ? 'now' : c[axis.value] < now.value ? 'done' : '')
const known = computed(() => s.value >= 1)      // the number in a cell is the rank that owns it

// slices: slice z at base + z * offset; the offset is small while the cube is closed
const C = 74, S = P * C, GAP = 30, UP = 40, BX = 62, BY = 176
const off = computed(() => (s.value === 0 ? { x: 38, y: -38 } : { x: S + GAP, y: -UP }))
const back = [...IDX].reverse()                // draw back to front
const DOT = [12, C - 12]
const bounds = [0, 1]                          // the two borders between three cells in a row
const arrow = (a, t) => ({ opacity: axis.value === a && now.value > t ? 1 : 0 })

// schedule: one row per rank, one column per time; the marker's home is the start of its row
const RX = 846, HX = RX + 22, TX = RX + 64, TW = 112, TG = 8, RY = 48, RP = 44, RH = 36
const ranks = Array.from({ length: P * P }, (_, r) => r)
const works = (r, t) => cells.filter((c) => owner(c) === r && c[axis.value] === t)
const spot = (r) => {
  const w = now.value < 0 ? [] : works(r, now.value)
  if (!w.length) return { x: HX, y: RY + r * RP + RH / 2 }
  const c = w[(w.length - 1) / 2]              // the middle one when a rank has a whole row
  return { x: BX + c.z * (S + GAP) + (c.x + 0.5) * C, y: BY - c.z * UP + (c.y + 0.5) * C }
}
const active = computed(() => ranks.filter((r) => now.value >= 0 && works(r, now.value).length).length)
const head = computed(() => (s.value <= 1 ? 'number = the rank that owns the cell'
  : contrast.value ? `not BT: one rank per row, along y, time ${now.value + 1}`
  : `solve ${'xyz'.indexOf(axis.value) + 1} of 3: along ${axis.value}, time ${now.value + 1}`))
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 -2 1268 584" width="1268" height="584" :data-busy="busy">
    <defs>
      <marker id="ovbt-arw" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="3.2" markerHeight="3.2" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="var(--tb-teal)" />
      </marker>
      <marker id="ovbt-ax" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="#333333" />
      </marker>
    </defs>

    <text x="0" y="26" class="em fade" :style="{ opacity: s >= 1 ? 1 : 0 }">{{ head }}</text>
    <g v-for="z in back" :key="'s' + z" class="mv" :style="{ transform: `translate(${BX + z * off.x}px, ${BY + z * off.y}px)` }">
      <g v-for="c in cells.filter((k) => k.z === z)" :key="c.x + '' + c.y" :transform="`translate(${c.x * C} ${c.y * C})`">
        <rect :width="C" :height="C" class="cell" :class="state(c)" />
        <template v-for="a in DOT" :key="a"><circle v-for="b in DOT" :key="b" :cx="a" :cy="b" r="4.5" class="pt" /></template>
        <text :x="C / 2" :y="C / 2 + 9" text-anchor="middle" class="num fade" :style="{ opacity: known ? 1 : 0 }">{{ owner(c) }}</text>
      </g>
      <template v-for="t in bounds" :key="'b' + t">
        <path v-for="i in IDX" :key="'x' + i" :d="`M${(t + 1) * C - 13} ${(i + 0.5) * C}h25`" class="big fade" marker-end="url(#ovbt-arw)" :style="arrow('x', t)" />
        <path v-for="i in IDX" :key="'y' + i" :d="`M${(i + 0.5) * C} ${(t + 1) * C - 13}v25`" class="big fade" marker-end="url(#ovbt-arw)" :style="arrow('y', t)" />
      </template>
      <rect v-for="c in cells.filter((k) => k.z === z && owner(k) === 0)" :key="'o' + c.x + c.y" :x="c.x * C + 3" :y="c.y * C + 3" :width="C - 6" :height="C - 6" class="own fade" :style="{ opacity: known ? 1 : 0 }" />
    </g>
    <path v-for="t in bounds" :key="'z' + t" :d="`M${BX + t * (S + GAP) + S - 10} ${BY - t * UP + S / 2 - 32}l46 -8`" class="big fade" marker-end="url(#ovbt-arw)" :style="arrow('z', t)" />

    <!-- axes -->
    <path :d="`M${BX} ${BY + S + 26}h${S}`" class="ax" marker-end="url(#ovbt-ax)" />
    <text :x="BX + S / 2" :y="BY + S + 58" text-anchor="middle" class="lab axl" :class="{ on: s >= 2 && axis === 'x' }">x</text>
    <path :d="`M${BX - 24} ${BY}v${S}`" class="ax" marker-end="url(#ovbt-ax)" />
    <text :x="BX - 48" :y="BY + S / 2 + 8" text-anchor="middle" class="lab axl" :class="{ on: axis === 'y' }">y</text>
    <g class="fade" :style="{ opacity: s === 0 ? 1 : 0 }">
      <path :d="`M${BX + S + 26} ${BY + S + 8}L${BX + S + 102} ${BY + S - 68}`" class="ax" marker-end="url(#ovbt-ax)" />
      <text :x="BX + S + 88" :y="BY + S - 10" class="lab">z</text>
    </g>
    <g class="fade" :style="{ opacity: s >= 1 ? 1 : 0 }">
      <path :d="`M${BX + S + 30} ${BY + S + 26}L${BX + 3 * S + 60} ${BY + S - 50}`" class="ax" marker-end="url(#ovbt-ax)" />
      <text :x="BX + 2 * S + 60" :y="BY + S + 28" class="lab axl" :class="{ on: axis === 'z' }">z, front to back</text>
    </g>

    <!-- schedule -->
    <text :x="RX" y="26" class="lab">rank</text>
    <text v-for="t in IDX" :key="'h' + t" :x="TX + t * (TW + TG) + TW / 2" y="26" text-anchor="middle" class="lab axl" :class="{ on: now === t }">time {{ t + 1 }}</text>
    <g v-for="r in ranks" :key="'r' + r">
      <circle :cx="HX" :cy="RY + r * RP + RH / 2" r="17" class="home" />
      <text :x="HX" :y="RY + r * RP + RH / 2 + 8" text-anchor="middle" class="num">{{ r }}</text>
      <rect v-for="t in IDX" :key="t" :x="TX + t * (TW + TG)" :y="RY + r * RP" :width="TW" :height="RH" class="slot"
        :class="now >= t && works(r, t).length ? (now === t ? 'now' : 'done') : ''" />
    </g>
    <text :x="RX" :y="RY + 9 * RP + 40" class="em fade" :style="{ opacity: s >= 2 ? 1 : 0 }">computing now: {{ active }} of 9 ranks</text>

    <!-- the ranks -->
    <g v-for="r in ranks" :key="'m' + r" class="mv" :style="{ transform: `translate(${spot(r).x}px, ${spot(r).y}px)` }">
      <circle r="17" class="rk" :class="{ low: r < 3 }" />
      <text y="8" text-anchor="middle" class="rkn" :class="{ low: r < 3 }">{{ r }}</text>
    </g>

    <!-- legend -->
    <g transform="translate(0 548)">
      <circle cx="14" cy="8" r="4.5" class="pt" /><text x="30" y="17" class="cap">grid point</text>
      <circle cx="173" cy="9" r="13" class="rk low" /><text x="196" y="17" class="cap">rank 0 to 2</text>
      <circle cx="343" cy="9" r="13" class="rk" /><text x="366" y="17" class="cap">other ranks</text>
      <g class="fade" :style="{ opacity: s >= 1 ? 1 : 0 }">
        <rect x="506" y="-3" width="24" height="24" class="own" /><text x="542" y="17" class="cap">cells of rank 0</text>
      </g>
      <g class="fade" :style="{ opacity: s >= 2 ? 1 : 0 }">
        <rect x="724" y="-4" width="26" height="26" class="cell now" /><text x="762" y="17" class="cap">computing</text>
        <rect x="894" y="-4" width="26" height="26" class="cell done" /><text x="932" y="17" class="cap">done</text>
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
.num { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.cell, .slot { fill: #ffffff; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.cell.done, .slot.done { fill: #d9f7e4; }
.cell.now, .slot.now { fill: #6eea9e; }
.home { fill: none; stroke: #aeacac; stroke-width: 1.5; stroke-dasharray: 4 4; }
.rk { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; }
.rk.low { fill: var(--tb-teal); }
.rkn { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.rkn.low { fill: #ffffff; }
.own { fill: none; stroke: var(--tb-teal); stroke-width: 5; }
.pt { fill: #aeacac; }
.ax { fill: none; stroke: #333333; stroke-width: 2; }
.big { fill: none; stroke: var(--tb-teal); stroke-width: 6; }
.mv { transition: transform var(--mo-move) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
