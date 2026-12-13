<script setup>
import { computed, useId } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Archetype D: one lane per rank; labelled blocks move between lanes and slots, and messages
// (accent arrows) appear per click. Generalizes OvAppColl (allreduce: vectors gather into a sum
// and come back; alltoall: blocks transpose), the exchanges of OvAppMG and OvAppLU, and the rank
// dots of OvPlacement.
//
// Positions are { r, c }: lane r (rank, fractions allowed, 1.5 = between rank 1 and 2) and
// slot c (column, 0-based; columns past the last rank slot make a hub area on the right).
// Every per-step field takes one value (all steps) or an array indexed by step; an array
// shorter than the number of steps keeps its last value.
//
// Props
//   ranks    number of lanes, or their labels (default 'rank i')
//   steps    number of click states (default 4)
//   tokens   [{ text, pos, show?, fill?, w?, d? }]: a block.
//            pos: position (per step); show: visible (per step, default true);
//            fill: 'base' | 'svc' (default) | 'bar' | 'hot' (per step); w: width in slots;
//            d: stagger index, delay = d × var(--mo-move) / 10
//   ghosts   [{ r, c, w? }]: dashed empty slots, always shown
//   msgs     [{ from, to, at, label? }]: an arrow between two positions, shown at the steps in
//            `at` (array) or from step `at` on (number). Adjacent lanes or slots: straight;
//            farther apart in one column: a bracket on the right of that column
//   captions heading per step (English), above the lanes
//   foot     accent line per step, bottom right (English)
//   notes    muted lines per step, top right of the lanes (English)
//   cellW, cellH, gapX, pitch   block size, slot gap, lane pitch (default 150, 90, 24, 112)
//   x0       left edge of slot 0 (default 200; the lane labels sit left of it)
//   width    viewBox width (1264 next to a note column, 1760 without)
//   id       key for useClicks when the same slide has two instances
//
// Example (each rank passes its block to the next)
//   <ArchRanks :ranks="3" :tokens="[0, 1, 2].map((i) => ({ text: 'block ' + i,
//     pos: [{ r: i, c: 0 }, { r: i, c: 0 }, { r: (i + 1) % 3, c: 1 }] }))"
//     :msgs="[0, 1, 2].map((i) => ({ from: { r: i, c: 0 }, to: { r: (i + 1) % 3, c: 0 }, at: [1] }))" />
const props = defineProps({
  ranks: { type: [Number, Array], default: 4 },
  steps: { type: Number, default: 4 },
  tokens: { type: Array, default: () => [] },
  ghosts: { type: Array, default: () => [] },
  msgs: { type: Array, default: () => [] },
  captions: { type: Array, default: () => [] },
  foot: { type: Array, default: () => [] },
  notes: { type: Array, default: () => [] },
  cellW: { type: Number, default: 150 },
  cellH: { type: Number, default: 90 },
  gapX: { type: Number, default: 24 },
  pitch: { type: Number, default: 112 },
  x0: { type: Number, default: 200 },
  width: { type: Number, default: 1264 },
  id: { type: String, default: '' },
})
const clk = useClicks('ArchRanks:' + props.id + ':' + props.tokens.map((t) => t.text).join('|'))
const s = computed(() => Math.min(clk.value, props.steps - 1))
const mid = 'archranks-' + useId().replace(/[^A-Za-z0-9_-]/g, '')

const lanes = Array.isArray(props.ranks) ? props.ranks : Array.from({ length: props.ranks }, (_, i) => `rank ${i}`)
const at = (v, k) => (Array.isArray(v) ? v[Math.min(k, v.length - 1)] : v)
const hasCap = props.captions.some(Boolean)
const TOP = hasCap ? 64 : 0
const X = (c) => props.x0 + c * (props.cellW + props.gapX)
const Y = (r) => TOP + r * props.pitch
const lanesH = (lanes.length - 1) * props.pitch + props.cellH
const hasFoot = props.foot.some(Boolean)
const H = TOP + lanesH + (hasFoot ? 64 : 0)

const tokStyle = (t) => {
  const p = at(t.pos, s.value)
  const vis = at(t.show ?? true, s.value)
  return { transform: `translate(${X(p.c)}px, ${Y(p.r)}px)`, opacity: vis ? 1 : 0, transitionDelay: `calc(var(--mo-move) * ${t.d || 0} / 10)` }
}
const tokW = (t) => (t.w || 1) * props.cellW + ((t.w || 1) - 1) * props.gapX
const tokFill = (t) => 'f-' + at(t.fill ?? 'svc', s.value)

// message route between two block edges
const BR = 40 // bracket offset right of a column
const route = (m) => {
  const a = m.from, b = m.to
  const ax = X(a.c), ay = Y(a.r), bx = X(b.c), by = Y(b.r)
  const W = props.cellW, Hc = props.cellH
  if (a.c === b.c && Math.abs(a.r - b.r) <= 1) {
    const down = b.r > a.r
    return [[ax + W / 2, down ? ay + Hc : ay], [bx + W / 2, down ? by : by + Hc]]
  }
  if (a.c === b.c) {
    const xr = ax + W + BR
    return [[ax + W, ay + Hc / 2], [xr, ay + Hc / 2], [xr, by + Hc / 2], [bx + W, by + Hc / 2]]
  }
  if (a.r === b.r) {
    const ltr = b.c > a.c
    return [[ltr ? ax + W : ax, ay + Hc / 2], [ltr ? bx : bx + W, by + Hc / 2]]
  }
  const ltr = b.c > a.c
  const x1 = ltr ? ax + W : ax, xm = ltr ? bx - props.gapX / 2 : bx + W + props.gapX / 2
  return [[x1, ay + Hc / 2], [xm, ay + Hc / 2], [xm, by + Hc / 2], [ltr ? bx : bx + W, by + Hc / 2]]
}
const routes = props.msgs.map((m) => route(m).map((p) => p.join(',')).join(' '))
const msgOn = (m) => (Array.isArray(m.at) ? m.at.includes(s.value) : s.value >= (m.at ?? 1))
const msgLab = (m) => {
  const p = route(m), a = p[0], b = p[p.length - 1]
  return { x: (a[0] + b[0]) / 2 + 12, y: (a[1] + b[1]) / 2 + 8 }
}
const capt = computed(() => at(props.captions, s.value) || '')
const footT = computed(() => at(props.foot, s.value) || '')
const noteT = computed(() => at(props.notes, s.value) || [])
</script>

<template>
  <svg class="dg arch" :viewBox="`-10 -10 ${width + 10} ${H + 20}`" :width="width" :height="H + 10">
    <defs>
      <marker :id="mid" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="5" markerHeight="5" orient="auto">
        <path d="M0,0 L10,5 L0,10 z" class="head" />
      </marker>
    </defs>
    <text v-if="hasCap" x="0" y="28" class="hd">{{ capt }}</text>

    <text v-for="(l, i) in lanes" :key="'l' + i" x="0" :y="Y(i) + cellH / 2 + 9" class="lab">{{ l }}</text>
    <rect v-for="(g, k) in ghosts" :key="'g' + k" :x="X(g.c)" :y="Y(g.r)" :width="(g.w || 1) * cellW + ((g.w || 1) - 1) * gapX" :height="cellH" class="slot" />

    <g v-for="(t, k) in tokens" :key="'t' + k" class="mv" :style="tokStyle(t)">
      <rect x="0" y="0" :width="tokW(t)" :height="cellH" class="box" :class="tokFill(t)" />
      <text :x="tokW(t) / 2" :y="cellH / 2 + 9" text-anchor="middle" class="in" :class="{ light: tokFill(t) === 'f-hot' }">{{ t.text }}</text>
    </g>

    <g v-for="(m, k) in msgs" :key="'m' + k" class="fade" :style="{ opacity: msgOn(m) ? 1 : 0 }">
      <polyline :points="routes[k]" class="msg" :marker-end="`url(#${mid})`" />
      <text v-if="m.label" :x="msgLab(m).x" :y="msgLab(m).y" class="cap">{{ m.label }}</text>
    </g>

    <text v-for="(l, k) in (Array.isArray(noteT) ? noteT : [noteT])" :key="'n' + k + l" :x="width" :y="TOP + 28 + k * 32" text-anchor="end" class="cap">{{ l }}</text>
    <text v-if="hasFoot" :x="width" :y="H - 12" text-anchor="end" class="em">{{ footT }}</text>
  </svg>
</template>

<style scoped>
/* shared archetype look: same block in ArchCells, ArchCompare, ArchFlow, ArchRanks */
.arch { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 28px; font-weight: 600; fill: var(--tb-ink); }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.in { font-size: 24px; fill: var(--tb-ink); transition: fill var(--mo-fade) var(--mo-ease); }
.in.light { fill: #ffffff; }
.box { stroke: #1a1a1a; stroke-width: 2; transition: fill var(--mo-fade) var(--mo-ease); }
.f-base { fill: #e7e7e7; }
.f-outer { fill: #aeacac; }
.f-svc { fill: #adf0c7; }
.f-bar { fill: #6eea9e; }
.f-hot { fill: var(--tb-teal); }
.f-off { fill: #ffffff; }
.mv { transition: transform var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
/* archetype-specific */
.slot { fill: none; stroke: #aeacac; stroke-width: 2; stroke-dasharray: 8 6; }
.msg { fill: none; stroke: var(--tb-teal); stroke-width: 4; }
.head { fill: var(--tb-teal); }
</style>
