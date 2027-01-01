<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview deck: what the tracer adds to one MPI call, and whether it changes the answer.
// Order of the added parts from src/libibtrace/trace.c and hooks/mpi.c in seanyeh77/ibtrace: wrapper, counter read,
// the real call, record, counter read (the last read comes after the record, so writing it counts as inside MPI).
// 23 ns is both clock reads and preparing the arguments; it is (mpi1.rec0 - mpi0.rec0) / 4, and both settings pass through the wrapper,
// so the pass-through itself is not in it (docs/plan/MPI_HOOK_TEST.md C1).
// Costs per MPI call: 23 and 48 ns job 2128153, 99 ns (both reads together) job 2129660.
// 0 to 21 %: 2026-11-14_direction_verdict.md section 3. 1.02: injection_matrix/RESULTS.md, 32 pairs.
// MG example: medians from docs/model/V6_EVAL_RUNS.csv (MG, I1; 10 runs without the tracer, 3 with it):
// with the empty loop 1315.3 and 1509.5 ms, without it 993.7 and 1193.8 ms, so 321.6 and 315.7 ms are saved.
// Step 0: one call without and with the tracer. 1: wrapper. 2: both counter reads. 3: record. Each part pushes the
// rest of the row to the right. 4: whole program. 5: the tracer's extra time is in both runs, so the
// time saved stays the same. 6: the same comparison over all pairs.
// The added parts are drawn larger than scale; the bars of steps 4 to 6 are to scale.
// part 1: one MPI call, steps 0 to 4 (4: all layers, (2391 - 565) / 4 = 456 ns per call, job 2129660 cost.txt).
// part 2: the whole program, steps 0 to 3 (0: run time, 1: MG example, 2: exception, BT from 8 to 4 NICs, 3: the 32 pairs).
// BT example, same file: 3732.2 to 3105.8 ms without the tracer, 3732.9 to 3369.4 ms with it, so 626.4 and 363.6 ms are saved.
// The MG and BT bars have different scales (px per ms), which the BT heading says.
const props = defineProps({ part: { type: Number, default: 1 } })
const P2 = props.part === 2
const clk = useClicks('OvCost:' + props.part)
const s = computed(() => clk.value + (P2 ? 4 : 0))
const X0 = 150, BH = 72, Y = [40, 150]
const parts = [
  { k: 'p0', t: ['program'], w: 110, at: 0, c: 'prog' },
  { k: 'hook', t: ['read', 'clock'], w: 130, at: 1, c: 'add', cost: '23 ns' },
  { k: 'r0', t: ['read', 'counters'], w: 130, at: 2, c: 'add' },
  { k: 'mpi', t: ['MPI_Send'], w: 220, at: 0, c: 'mpi' },
  { k: 'rec', t: ['write', 'record'], w: 130, at: 3, c: 'add', cost: '48 ns' },
  { k: 'r1', t: ['read', 'counters'], w: 130, at: 2, c: 'add' },
  { k: 'p1', t: ['program'], w: 110, at: 0, c: 'prog' },
]
const lay = (n) => { let x = X0; return parts.map((p) => { const w = p.at <= n ? p.w : 0, o = { ...p, x, w, on: p.at <= n }; x += w; return o }) }
const off = lay(0).filter((p) => p.on)
const row = computed(() => lay(s.value))
const mid = (k) => { const p = row.value.find((q) => q.k === k); return p.x + p.w / 2 }
const on = (n) => ({ opacity: s.value >= n ? 1 : 0 })
const cur = (p) => p.at > 0 && p.at === s.value

const BY = Y[1] + BH, BR = BY + 50          // bracket that joins the two reads
const ONE = 600, HB = 36                     // bar length that stands for 1
const G = P2 ? [40, 218] : [388, 536]                         // headings of the two bar groups
const bars = [
  { at: 4, y: G[0], h: 'run time of the whole program: MG, LU and BT, 11 states each', more: 0.21, v: '4 to 21 % more in 32 of 33 states' },
]
const ex = (rows, y, k) => rows.map((q, i) => { let x = X0; return { ...q, y: y + 14 + i * 50, seg: q.seg.map(([c, v, t]) => { const o = { c, t, x, w: v * k }; x += o.w; return o }), end: x } })
const mg = ex([
  { l: 'tracer off', r: '1315 to 994 ms', seg: [['prog', 993.7, '994 ms'], ['save', 321.6, '322 ms']] },
  { l: 'tracer on', r: '1510 to 1194 ms', seg: [['add', 200.1, '+200 ms'], ['prog', 993.7, '994 ms'], ['save', 315.7, '316 ms']] },
], G[1], 0.5)
const bt = ex([
  { l: 'tracer off', r: '3732 to 3106 ms', seg: [['prog', 3105.8, '3106 ms'], ['save', 626.4, '626 ms']] },
  { l: 'tracer on', r: '3733 to 3369 ms', seg: [['add', 263.6, '+264'], ['prog', 3105.8, '3106 ms'], ['save', 363.6, '364 ms']] },
], G[1] + 186, 0.24)
const exs = [
  { at: 5, y: G[1], h: 'MG, competing program removed: run time after it, and the time saved', q: mg },
  { at: 6, y: G[1] + 186, h: 'BT, from 8 to 4 NICs (different bar scale): run time after it, and the time saved', q: bt },
]
</script>

<template>
  <svg class="dg ovcs" :viewBox="`-2 -2 1266 ${P2 ? 640 : 430}`" width="1266" :height="P2 ? 640 : 430">
    <g v-if="!P2">
    <text x="0" :y="Y[0] + BH / 2 + 8" class="lab">tracer off</text>
    <text x="0" :y="Y[1] + BH / 2 + 8" class="lab">tracer on</text>
    <text :x="X0" y="22" class="cap">one MPI call</text>
    <g v-for="p in off" :key="p.k">
      <rect :x="p.x" :y="Y[0]" :width="p.w" :height="BH" class="bx" :class="p.c" />
      <text :x="p.x + p.w / 2" :y="Y[0] + BH / 2 + 8" text-anchor="middle" class="lab">{{ p.t[0] }}</text>
    </g>
    <g v-for="p in row" :key="p.k" class="mv" :style="{ transform: `translateX(${p.x}px)`, opacity: p.on ? 1 : 0 }">
      <rect :y="Y[1]" :height="BH" class="bx mv" :class="[p.c, { cur: cur(p) }]" :style="{ width: `${p.w}px` }" />
      <text v-for="(t, j) in p.t" :key="j" :x="parts.find((q) => q.k === p.k).w / 2" :y="Y[1] + BH / 2 + 8 + (j - (p.t.length - 1) / 2) * 28"
        text-anchor="middle" class="lab">{{ t }}</text>
      <text v-if="p.cost" :x="parts.find((q) => q.k === p.k).w / 2" :y="BY + 32" text-anchor="middle" class="ns">{{ p.cost }}</text>
    </g>
    <g class="fade" :style="on(2)">
      <path class="br" :style="{ d: `path('M${mid('r0')} ${BY + 6}V${BR}H${mid('r1')}V${BY + 6}')` }" />
      <text class="ns mv" x="0" :y="BR + 32" text-anchor="middle" :style="{ transform: `translateX(${(mid('r0') + mid('r1')) / 2}px)` }">99 ns, both reads</text>
    </g>
    <text class="cap fade" :style="on(1)" x="1260" y="22" text-anchor="end">added parts drawn larger than scale</text>

    <g class="fade" :style="on(4)">
      <text class="ns" :x="X0" y="376">MPI layer: 23 + 99 + 48 + 100 (write two totals) = about 270 ns</text>
      <text class="ns" :x="X0" y="416">all layers: 270 + 190 (the rest, such as UCP and UCT) = about 460 ns</text>
    </g>
    </g>
    <g v-if="P2">
    <g v-for="b in bars" :key="b.at" class="fade" :style="on(b.at)">
      <text :x="X0" :y="b.y" class="cap">{{ b.h }}</text>
      <text x="0" :y="b.y + 40" class="lab">tracer off</text>
      <text x="0" :y="b.y + 84" class="lab">tracer on</text>
      <rect :x="X0" :y="b.y + 14" :width="ONE" :height="HB" class="bx prog" />
      <rect :x="X0" :y="b.y + 58" :width="ONE" :height="HB" class="bx prog" />
      <rect :x="X0 + ONE" :y="b.y + 58" :height="HB" class="bx add mv" :style="{ width: `${s >= b.at ? ONE * b.more : 0}px` }" />
      <text :x="X0 + ONE * (1 + b.more) + 18" :y="b.y + 85" class="ns">{{ b.v }}</text>
    </g>
    <text class="cap fade" :style="on(4)" :x="X0" :y="G[0] + 128">the other state: BT with all 8 NICs, 3732.2 ms off, 3732.9 ms on (0.7 ms more)</text>
    <g v-for="e in exs" :key="e.at" class="fade" :style="on(e.at)">
      <text :x="X0" :y="e.y" class="cap">{{ e.h }}</text>
      <g v-for="q in e.q" :key="q.l">
        <text :x="q.end + 18" :y="q.y + 29" class="ns">{{ q.r }}</text>
        <text x="0" :y="q.y + 28" class="lab">{{ q.l }}</text>
        <g v-for="b in q.seg" :key="b.c">
          <rect :x="b.x" :y="q.y" :width="b.w" height="40" class="bx" :class="b.c" />
          <text :x="b.x + b.w / 2" :y="q.y + 28" text-anchor="middle" class="lab">{{ b.t }}</text>
        </g>
      </g>
    </g>
    <text class="ns fade" :style="on(7)" :x="X0" :y="G[1] + 370">two small communication programs, 32 pairs</text>
    <text class="cap fade" :style="on(7)" :x="X0" :y="G[1] + 406">time saved with the tracer: 20 no clear difference, 10 different in size, 2 not visible</text>
    </g>
  </svg>
</template>

<style scoped>
.ovcs { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.ns { font-size: 26px; font-weight: 600; fill: var(--tb-teal); }
.bx { stroke: #1a1a1a; stroke-width: 2; }
.prog { fill: #e7e7e7; }
.mpi { fill: #6eea9e; }
.add { fill: #adf0c7; }
.save { fill: #ffffff; stroke: var(--tb-teal); stroke-width: 4; }
.cur { stroke: var(--tb-teal); stroke-width: 4; }
.br { fill: none; stroke: #333333; stroke-width: 2; transition: d var(--mo-move) var(--mo-ease); }
.mv { transition: transform var(--mo-move) var(--mo-ease), width var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
