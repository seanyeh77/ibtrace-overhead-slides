<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Archetype A: a grid of cells whose value and fill change per click (a worked example, step by
// step). Generalizes OvCalcLU (points and their update order), OvAppLU (wavefront over tiles),
// OvAppMG (tiles lighting up) and the number row of OvCalcMGcycle.
//
// Props
//   rows, cols   grid size (a single row: rows = 1)
//   steps        one entry per click state (step 0 = before any click). Each entry may set:
//                  values   cell texts, row-major: an array, or one string split on spaces
//                           ('_' = empty cell). Left out: the previous step's values stay.
//                  states   cell fills, one character per cell, row-major (spaces ignored):
//                           '-' base #e7e7e7, 'x' outer #aeacac, 's' service #adf0c7,
//                           'b' bar #6eea9e, 'h' accent (one highlight), 'o' white.
//                           Left out: the previous step's fills stay.
//                  order    stagger of this step's change: 'none' (default), 'diag', 'rdiag'
//                           (from the opposite corner), 'row', 'col'
//                  caption  heading line above the grid (English)
//                  foot     accent line under the grid, right-aligned (English)
//   legend       [{ state: 'h', text: 'the point being updated', steps: [1] }]; steps optional
//   side         short label lines left of the grid, e.g. ['16 ranks,', 'one pencil each']
//   shape        'square' (default) or 'circle'
//   size, gap    cell size and gap in px (default 96, 14)
//   width        viewBox width (1264 next to a note column, 1760 without)
//   x0           left edge of the grid (default: centred)
//   id           key for useClicks when the same slide has two instances
//
// Example
//   <ArchCells :rows="1" :cols="6" :steps="[
//     { values: '0 0 0 0 0 100', states: '-----b', caption: 'a row of unknowns' },
//     { values: '0 0 0 0 25 100', states: '----hb', order: 'rdiag', caption: 'one sweep' },
//   ]" />
const props = defineProps({
  rows: { type: Number, required: true },
  cols: { type: Number, required: true },
  steps: { type: Array, required: true },
  legend: { type: Array, default: () => [] },
  side: { type: Array, default: () => [] },
  shape: { type: String, default: 'square' },
  size: { type: Number, default: 96 },
  gap: { type: Number, default: 14 },
  width: { type: Number, default: 1264 },
  x0: { type: Number, default: null },
  id: { type: String, default: '' },
})
const clk = useClicks('ArchCells:' + props.id + ':' + props.rows + 'x' + props.cols)
const s = computed(() => Math.min(clk.value, props.steps.length - 1))
const N = props.rows * props.cols

const toVals = (v) => (Array.isArray(v) ? v.map(String) : String(v).trim().split(/\s+/)).map((t) => (t === '_' ? '' : t))
const toStates = (v) => (Array.isArray(v) ? v : String(v).replace(/\s+/g, '').split(''))
// carry values and fills forward from step to step
const full = []
for (let k = 0; k < props.steps.length; k++) {
  const st = props.steps[k]
  const prev = full[k - 1]
  full.push({
    values: st.values != null ? toVals(st.values) : prev ? prev.values : Array(N).fill(''),
    states: st.states != null ? toStates(st.states) : prev ? prev.states : Array(N).fill('-'),
    order: st.order || 'none',
  })
}
// value runs: one text element per stretch of steps where a cell keeps the same text,
// so a changed number cross-fades with the same delay as its fill
const runs = []
for (let i = 0; i < N; i++) {
  let start = 0
  for (let k = 1; k <= full.length; k++) {
    if (k === full.length || full[k].values[i] !== full[k - 1].values[i]) {
      runs.push({ i, from: start, to: k - 1, text: full[start].values[i] })
      start = k
    }
  }
}

const P = props.size + props.gap
const GW = props.cols * P - props.gap
const GH = props.rows * P - props.gap
const hasCap = props.steps.some((t) => t.caption)
const hasFoot = props.steps.some((t) => t.foot)
const TOP = hasCap ? 64 : 0
const GX = props.x0 ?? Math.max(0, (props.width - GW) / 2)
const cx = (i) => GX + (i % props.cols) * P
const cy = (i) => TOP + Math.floor(i / props.cols) * P
const H = TOP + GH + (hasFoot ? 64 : 0)
const LX = GX + GW + 56

const fillOf = { '-': 'f-base', x: 'f-outer', s: 'f-svc', b: 'f-bar', h: 'f-hot', o: 'f-off' }
const cls = (i) => fillOf[full[s.value].states[i]] || 'f-base'
const rank = (i) => {
  const r = Math.floor(i / props.cols), c = i % props.cols
  const o = full[s.value].order
  if (o === 'diag') return r + c
  if (o === 'rdiag') return props.rows + props.cols - 2 - (r + c)
  if (o === 'row') return r
  if (o === 'col') return c
  return 0
}
const delay = (i) => ({ transitionDelay: `calc(var(--mo-fade) * ${rank(i)} / 2)` })
const runOn = (u) => s.value >= u.from && s.value <= u.to
const legendOn = (l) => !l.steps || l.steps.includes(s.value)
// a legend entry takes the row after the entries visible at this step, so hidden ones leave no gap
const legendRow = (k) => props.legend.slice(0, k).filter(legendOn).length
const capt = computed(() => props.steps[s.value].caption || '')
const foot = computed(() => props.steps[s.value].foot || '')
</script>

<template>
  <svg class="dg arch" :viewBox="`-10 -10 ${width + 10} ${H + 20}`" :width="width" :height="H + 10">
    <text v-if="hasCap" x="0" y="28" class="hd">{{ capt }}</text>

    <text v-for="(l, k) in side" :key="'sd' + k" x="0" :y="TOP + 28 + k * 32" class="lab">{{ l }}</text>

    <g v-for="i in N" :key="'c' + i">
      <rect v-if="shape === 'square'" :x="cx(i - 1)" :y="cy(i - 1)" :width="size" :height="size" class="box" :class="cls(i - 1)" :style="delay(i - 1)" />
      <circle v-else :cx="cx(i - 1) + size / 2" :cy="cy(i - 1) + size / 2" :r="size / 2" class="box" :class="cls(i - 1)" :style="delay(i - 1)" />
    </g>
    <text v-for="(u, k) in runs" :key="'v' + k" :x="cx(u.i) + size / 2" :y="cy(u.i) + size / 2 + 9" text-anchor="middle"
      class="in fade" :class="{ light: cls(u.i) === 'f-hot' }" :style="{ opacity: runOn(u) ? 1 : 0, ...delay(u.i) }">{{ u.text }}</text>

    <g v-for="(l, k) in legend" :key="'lg' + k" class="fade" :style="{ opacity: legendOn(l) ? 1 : 0 }">
      <rect :x="LX" :y="TOP + legendRow(k) * 48" width="30" height="30" class="box" :class="fillOf[l.state] || 'f-base'" />
      <text :x="LX + 46" :y="TOP + legendRow(k) * 48 + 24" class="cap">{{ l.text }}</text>
    </g>

    <text v-if="hasFoot" :x="width" :y="H - 12" text-anchor="end" class="em">{{ foot }}</text>
  </svg>
</template>

<style scoped>
/* shared archetype look: same block in ArchCells, ArchCompare, ArchFlow, ArchRanks */
.arch { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 28px; font-weight: 600; fill: var(--tb-ink); }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.in { font-size: 24px; fill: var(--tb-ink); font-variant-numeric: tabular-nums; }
.in.light { fill: #ffffff; }
.box { stroke: #1a1a1a; stroke-width: 2; transition: fill var(--mo-fade) var(--mo-ease); }
.f-base { fill: #e7e7e7; }
.f-outer { fill: #aeacac; }
.f-svc { fill: #adf0c7; }
.f-bar { fill: #6eea9e; }
.f-hot { fill: var(--tb-teal); }
.f-off { fill: #ffffff; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease), fill var(--mo-fade) var(--mo-ease); }
</style>
