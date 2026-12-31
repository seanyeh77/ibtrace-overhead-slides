<script setup>
import { useClicks } from '../utils/clicks.js'

// Overview deck: how libibtrace catches a call. Sources in seanyeh77/ibtrace: hooks/mpi.c (P2P_SEND), trace.c
// (ibt_span_end_args: second clock read, then the record), docs/DESIGN.md sections 3.1 to 3.3.
// The record is a real one: logs/mpi_hook_test/2128153/A/mpi_known.late.default.seg0.r1/rank0.csv.mpi.csv, seq 1441.
// Step 0: the plain call. 1: the function of the same name is found first. 2: clock, real function, clock.
// 3: the record. 4: which layers use the same name (MPI, UCP) and which a replaced pointer (UCT, verbs data path).
const clk = useClicks('OvHook')
const on = (k) => ({ opacity: clk.value >= k ? 1 : 0 })
const only0 = () => ({ opacity: clk.value === 0 ? 1 : 0 })
const cur = (k) => ({ cur: clk.value === k })

const Y = 44, H = 240
const P = { x: 0, w: 230 }, T = { x: 370, w: 450 }, L = { x: 990, w: 274 }
const mid = (b) => b.x + b.w / 2
const ly = (i) => Y + 76 + i * 34                 // baseline of code line i in the wrapper
const code = [
  { at: 1, t: 'MPI_Send(...) {' },
  { at: 2, t: '  t0 = clock()' },
  { at: 2, t: '  PMPI_Send(...)' },
  { at: 2, t: '  t1 = clock()' },
  { at: 3, t: '  write record }' },
]
const CALL = ly(0) - 8, REAL = ly(2) - 8

const RY = 356, RH = 84
const widths = [220, 380, 230, 217, 217]
const cells = [
  ['call', 'MPI_Send'], ['start (ns)', '3554385787236389'], ['duration (ns)', '8200'], ['to rank', '1'], ['bytes', '8'],
].map(([h, v], i) => ({ h, v, w: widths[i], x: widths.slice(0, i).reduce((a, b) => a + b, 0) }))

const QY = 520, QH = 96
const low = [
  { x: 0, w: 180, c: 'prog', t: ['UCP'] },
  { x: 290, w: 270, c: 'prog', t: ['pointer table', 'ep_am_short'] },
  { x: 670, w: 250, c: 'add', t: ['libibtrace', 'same steps'] },
  { x: 1030, w: 234, c: 'lib', t: ['UCT', 'ep_am_short'] },
]
</script>

<template>
  <svg class="dg ovhk" viewBox="-2 -2 1268 622" width="1268" height="622">
    <defs>
      <marker id="ovhk-arw" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="#333333" />
      </marker>
    </defs>

    <rect :x="P.x" :y="Y" :width="P.w" :height="H" class="bx prog" />
    <text :x="mid(P)" :y="Y + 36" text-anchor="middle" class="lab">MPI program</text>
    <text :x="mid(P)" :y="ly(0)" text-anchor="middle" class="mono">MPI_Send(...)</text>
    <rect :x="L.x" :y="Y" :width="L.w" :height="H" class="bx lib" />
    <text :x="mid(L)" :y="Y + 36" text-anchor="middle" class="lab">MPI library</text>
    <text :x="mid(L)" :y="ly(0)" text-anchor="middle" class="mono">MPI_Send</text>
    <text :x="mid(L)" :y="ly(2)" text-anchor="middle" class="mono">PMPI_Send</text>

    <line class="ln fade" :style="only0()" :x1="P.x + P.w" :x2="L.x - 2" :y1="CALL" :y2="CALL" marker-end="url(#ovhk-arw)" />

    <g class="fade" :style="on(1)">
      <text :x="mid(T)" :y="Y - 16" text-anchor="middle" class="cap">loaded first</text>
      <text :x="mid(L)" :y="Y - 16" text-anchor="middle" class="cap">loaded later</text>
      <rect :x="T.x" :y="Y" :width="T.w" :height="H" class="bx add" :class="cur(1)" />
      <text :x="mid(T)" :y="Y + 36" text-anchor="middle" class="lab">libibtrace</text>
      <line class="ln" :x1="P.x + P.w" :x2="T.x - 2" :y1="CALL" :y2="CALL" marker-end="url(#ovhk-arw)" />
    </g>
    <text v-for="(c, i) in code" :key="i" :x="T.x + 90" :y="ly(i)" class="mono fade" :class="{ hot: clk === c.at }" :style="on(c.at)" xml:space="preserve">{{ c.t }}</text>
    <g class="fade" :style="on(2)">
      <line class="ln" :x1="T.x + T.w" :x2="L.x - 2" :y1="REAL" :y2="REAL" marker-end="url(#ovhk-arw)" />
      <text :x="(T.x + T.w + L.x) / 2" :y="REAL - 12" text-anchor="middle" class="cap">real call</text>
    </g>

    <g class="fade" :style="on(3)">
      <text x="0" :y="RY - 16" class="cap">one record in the ring of rank 0</text>
      <line class="ln" :x1="mid(T)" :x2="mid(T)" :y1="Y + H" :y2="RY - 2" marker-end="url(#ovhk-arw)" />
      <g v-for="c in cells" :key="c.h">
        <rect :x="c.x" :y="RY" :width="c.w" :height="RH" class="bx rec" />
        <text :x="c.x + 16" :y="RY + 32" class="cap">{{ c.h }}</text>
        <text :x="c.x + 16" :y="RY + 68" class="mono">{{ c.v }}</text>
      </g>
    </g>

    <g class="fade" :style="on(4)">
      <text x="0" :y="Y - 16" class="cap">MPI and UCP: same name</text>
      <text x="0" :y="QY - 18" class="cap">UCT and verbs data path: the pointer is replaced</text>
      <g v-for="(b, i) in low" :key="i">
        <rect :x="b.x" :y="QY" :width="b.w" :height="QH" class="bx" :class="[b.c, { cur: clk === 4 && i === 2 }]" />
        <text v-for="(t, j) in b.t" :key="j" :x="mid(b)" :y="QY + QH / 2 + 8 + (j - (b.t.length - 1) / 2) * 36"
          text-anchor="middle" :class="j ? 'mono' : 'lab'">{{ t }}</text>
        <line v-if="i" class="ln" :x1="low[i - 1].x + low[i - 1].w" :x2="b.x - 2" :y1="QY + QH / 2" :y2="QY + QH / 2" marker-end="url(#ovhk-arw)" />
      </g>
    </g>
  </svg>
</template>

<style scoped>
.ovhk { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.mono { font-size: 24px; font-family: var(--tb-mono); fill: var(--tb-ink); white-space: pre; }
.hot { fill: var(--tb-teal); }
.bx { stroke: #1a1a1a; stroke-width: 2; transition: stroke var(--mo-fade) var(--mo-ease), stroke-width var(--mo-fade) var(--mo-ease); }
.prog { fill: #e7e7e7; }
.add { fill: #adf0c7; }
.lib { fill: #6eea9e; }
.rec { fill: #ffffff; }
.cur { stroke: var(--tb-teal); stroke-width: 4; }
.ln { stroke: #333333; stroke-width: 2; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease), fill var(--mo-fade) var(--mo-ease); }
</style>
