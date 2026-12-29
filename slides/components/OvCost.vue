<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview deck: what the tracer adds to one MPI call, and whether it changes the answer.
// Order of the added parts from src/libibtrace/trace.c and hooks/mpi.c in seanyeh77/ibtrace: wrapper, counter read,
// the real call, record, counter read (the last read comes after the record, so writing it counts as inside MPI).
// Costs per MPI call: 23 and 48 ns job 2128153, 99 ns (both reads together) job 2129660.
// 0 to 21 %: 2026-11-14_direction_verdict.md section 3. 1.02: injection_matrix/RESULTS.md, 32 pairs.
// Step 0: one call without and with the tracer. 1: wrapper. 2: both counter reads. 3: record. Each part pushes the
// rest of the row to the right. 4: whole program. 5: slowdown measured with the tracer off and on.
// The added parts are drawn larger than scale; the bars of steps 4 and 5 are to scale.
const clk = useClicks('OvCost')
const s = computed(() => clk.value)
const X0 = 150, BH = 72, Y = [40, 150]
const parts = [
  { k: 'p0', t: ['program'], w: 110, at: 0, c: 'prog' },
  { k: 'hook', t: ['intercept'], w: 130, at: 1, c: 'add', cost: '23 ns' },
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
const G = [388, 536]                         // headings of the two bar groups
const bars = [
  { at: 4, y: G[0], h: 'run time of the whole program', more: 0.21, v: '0 to 21 % more' },
  { at: 5, y: G[1], h: 'slowdown from the same disturbance', more: 0.02, v: '1.02 times, median of 32 pairs' },
]
</script>

<template>
  <svg class="dg ovcs" viewBox="-2 -2 1266 650" width="1266" height="650">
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

    <g v-for="b in bars" :key="b.at" class="fade" :style="on(b.at)">
      <text :x="X0" :y="b.y" class="cap">{{ b.h }}</text>
      <text x="0" :y="b.y + 40" class="lab">tracer off</text>
      <text x="0" :y="b.y + 84" class="lab">tracer on</text>
      <rect :x="X0" :y="b.y + 14" :width="ONE" :height="HB" class="bx prog" />
      <rect :x="X0" :y="b.y + 58" :width="ONE" :height="HB" class="bx prog" />
      <rect :x="X0 + ONE" :y="b.y + 58" :height="HB" class="bx add mv" :style="{ width: `${s >= b.at ? ONE * b.more : 0}px` }" />
      <text :x="X0 + ONE * (1 + b.more) + 18" :y="b.y + 85" class="ns">{{ b.v }}</text>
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
.cur { stroke: var(--tb-teal); stroke-width: 4; }
.br { fill: none; stroke: #333333; stroke-width: 2; transition: d var(--mo-move) var(--mo-ease); }
.mv { transition: transform var(--mo-move) var(--mo-ease), width var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
