<script setup>
import { useClicks } from '../utils/clicks.js'

// Overview deck: the known-answer test of the MPI layer, tests/cli/mpi_known.c mode "late" in seanyeh77/ibtrace.
// Rank 0 computes 20 ms after a barrier and sends 8 bytes; rank 1 sits in MPI_Recv from the barrier on.
// Pass range and measured waits: docs/plan/MPI_HOOK_TEST_RESULTS.md, section 2 (job 2128153, default transport)
// and section 6 (job 2129180, UCX_TLS=self,rc_mlx5,ud_mlx5); 12 runs each, 20 iterations.
// Step 0: the arranged program. 1: the expected wait. 2: measured over shared memory. 3: measured over the NIC.
const clk = useClicks('OvKnown')
const X0 = 150, LEN = 800, BH = 68, Y = [84, 204], XE = X0 + LEN
const RY = (i) => 372 + i * 66
const rows = [
  { at: 1, l: 'arranged', v: '20 ms', s: 'pass range: 19.5 to 22 ms' },
  { at: 2, l: 'measured, shared memory', v: '20.001 to 20.002 ms', s: '' },
  { at: 3, l: 'measured, NIC', v: '20.001 to 20.003 ms', s: '' },
]
</script>

<template>
  <svg class="dg ovkn" viewBox="-2 -2 1266 530" width="1266" height="530">
    <defs>
      <marker id="ovkn-arw" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="#333333" />
      </marker>
    </defs>
    <text :x="X0" y="28" text-anchor="middle" class="cap">both start</text>
    <line :x1="X0" :x2="X0" y1="42" :y2="Y[1] + BH + 20" class="start" />
    <text v-for="(y, r) in Y" :key="r" x="0" :y="y + BH / 2 + 9" class="lab">rank {{ r }}</text>
    <rect :x="X0" :y="Y[0]" :width="LEN" :height="BH" class="busy" />
    <text :x="X0 + LEN / 2" :y="Y[0] + BH / 2 + 9" text-anchor="middle" class="lab">compute 20 ms</text>
    <rect :x="X0" :y="Y[1]" :width="LEN" :height="BH" class="wait" />
    <text :x="X0 + LEN / 2" :y="Y[1] + BH / 2 + 9" text-anchor="middle" class="lab">wait in MPI_Recv</text>
    <path :d="`M${XE + 2} ${Y[0] + BH / 2}h40V${Y[1] + BH / 2}h-36`" class="send" marker-end="url(#ovkn-arw)" />
    <text :x="XE + 60" :y="(Y[0] + Y[1] + BH) / 2 + 8" class="cap">send 8 bytes</text>
    <text x="0" :y="RY(0) - 46" class="cap">wait of rank 1</text>
    <g v-for="(r, i) in rows" :key="r.l" class="fade" :style="{ opacity: clk >= r.at ? 1 : 0 }">
      <text x="0" :y="RY(i)" class="big">{{ r.l }}</text>
      <text x="400" :y="RY(i)" class="big val" :class="{ cur: clk === r.at }">{{ r.v }}</text>
      <text x="760" :y="RY(i)" class="cap">{{ r.s }}</text>
    </g>
  </svg>
</template>

<style scoped>
.ovkn { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.big { font-size: 30px; fill: var(--tb-ink); }
.val { font-weight: 600; font-variant-numeric: tabular-nums; transition: fill var(--mo-fade) var(--mo-ease); }
.val.cur { fill: var(--tb-teal); }
.busy { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 2; }
.wait { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 2; }
.start { stroke: #333333; stroke-width: 2; stroke-dasharray: 6 6; }
.send { fill: none; stroke: #333333; stroke-width: 2; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
