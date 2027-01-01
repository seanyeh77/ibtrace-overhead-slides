<script setup>
import { useClicks } from '../utils/clicks.js'

// How the per-segment counters are read: one iteration of mpi_known "late" mode, 2 ranks.
// Values: job 2128153, logs/mpi_hook_test/2128153/A/mpi_known.late.default.seg1.r1/
// rank{0,1}.csv.mpi.csv, iteration 1 (the second MPI_Send / MPI_Recv), and check.txt (M4).
// The time axis is not to scale (the MPI calls are microseconds, the windows 20 ms).
// Step 0: two lanes, outside MPI (gray) and inside MPI (green), sync lines.
// Step 1: a counter read at every outermost MPI entry and exit.
// Step 2: the difference between two reads goes to the outside or the inside sum.
// Step 3: when a recorded call returns, the two sums are written and reset.
// Step 4: per thread, cfg + every out + every in = the thread's wall time (V1).
// plain: reader-facing wording for the overview deck, without the record names of the trace files.
defineProps({ plain: Boolean })
const clk = useClicks('SegTimeline')
const N = 4
const c = () => Math.min(clk.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })

const L0 = 40, L1 = 236, LH = 64            // lane tops, lane height
const XB = 110, XE = 1180                   // where the drawing starts and ends
const BW = 120                              // width of a short MPI call (not to scale)
const OUT = '#e7e7e7', IN = '#adf0c7'
// rank 0: Barrier | compute 20.001 ms | Send ; rank 1: Barrier | 1.056 us | Recv 20.003 ms
const lanes = [
  { y: L0, name: 'Rank 0', segs: [
    { x0: XB, x1: XB + BW, f: IN, t: 'Barrier' },
    { x0: XB + BW, x1: XE - BW, f: OUT, t: 'compute' },
    { x0: XE - BW, x1: XE, f: IN, t: 'Send' },
  ], reads: [XB, XB + BW, XE - BW, XE] },
  { y: L1, name: 'Rank 1', segs: [
    { x0: XB, x1: XB + BW, f: IN, t: 'Barrier' },
    { x0: XB + BW, x1: XB + BW + 50, f: OUT, t: '' },
    { x0: XB + BW + 50, x1: XE, f: IN, t: 'Recv: waiting' },
  ], reads: [XB, XB + BW, XB + BW + 50, XE] },
]
const syncs = [XB + BW, XE]
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1274 700" width="1264" height="690">
    <defs>
      <marker id="segtl-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0,0 L10,5 L0,10 z" fill="#333333" />
      </marker>
    </defs>
    <!-- sync lines across both lanes -->
    <line v-for="x in syncs" :key="'s' + x" :x1="x" :y1="L0 - 26" :x2="x" :y2="L1 + LH + 10"
      stroke="#333333" stroke-width="2" stroke-dasharray="8 6" />
    <g v-for="(ln, i) in lanes" :key="i">
      <text :x="0" :y="ln.y + 42" class="zt">{{ ln.name }}</text>
      <rect v-for="(s, j) in ln.segs" :key="j" :x="s.x0" :y="ln.y" :width="s.x1 - s.x0" :height="LH"
        :fill="s.f" stroke="#1a1a1a" stroke-width="2" />
      <text v-for="(s, j) in ln.segs" :key="'t' + j" :x="(s.x0 + s.x1) / 2" :y="ln.y + 42"
        text-anchor="middle" class="zs">{{ s.t }}</text>
      <!-- step 1: counter reads -->
      <g class="step" :style="on(1)">
        <line v-for="x in ln.reads" :key="'r' + x" :x1="x" :y1="ln.y - 22" :x2="x" :y2="ln.y + LH + 22"
          stroke="var(--accent)" stroke-width="4" />
      </g>
    </g>
    <text class="zs step" :style="on(1)" :x="XB + BW + 30" :y="L0 - 16">read() at each MPI entry and exit</text>
    <!-- step 2: what the long windows add up to -->
    <g class="step" :style="on(2)">
      <text :x="(XB + XE) / 2" :y="L0 + LH + 50" text-anchor="middle" class="t">outside 20.001 ms: task-clock 20.002 ms, 59.76 M cycles</text>
      <text :x="(XB + BW + 50 + XE) / 2" :y="L1 + LH + 50" text-anchor="middle" class="t">inside 20.003 ms: task-clock 20.005 ms, 59.77 M cycles</text>
    </g>
    <!-- step 3: the pair of records written after the call -->
    <g class="step" :style="on(3)">
      <rect :x="XB" y="420" :width="XE - XB" height="84" fill="#adf0c7" stroke="#1a1a1a" stroke-width="2" />
      <text :x="XB + 30" y="472" class="t">{{ plain ? 'rank 1, after MPI_Recv: outside 1.056 us, inside 20.003 ms' : 'after MPI_Recv: mpi_seg_out 1.056 us, mpi_seg_in 20.003 ms' }}</text>
      <line :x1="XE - 40" :y1="L1 + LH + 72" :x2="XE - 40" y2="416" stroke="#333333" stroke-width="2" marker-end="url(#segtl-arrow)" />
    </g>
    <!-- step 4: V1 -->
    <g class="step" :style="on(4)">
      <text :x="XB" y="560" class="t">{{ plain ? 'rank 1, whole test, all parts added: 2986.590 ms, same as the wall time' : 'rank 1: cfg 17.733 ms + 84 windows 2968.857 ms = 2986.590 ms = wall' }}</text>
    </g>
    <!-- legend -->
    <rect :x="XB" y="610" width="40" height="30" :fill="OUT" stroke="#1a1a1a" stroke-width="2" />
    <text :x="XB + 52" y="634" class="zs">outside MPI</text>
    <rect :x="XB + 230" y="610" width="40" height="30" :fill="IN" stroke="#1a1a1a" stroke-width="2" />
    <text :x="XB + 282" y="634" class="zs">inside MPI</text>
    <line :x1="XB + 450" y1="625" :x2="XB + 500" y2="625" stroke="#333333" stroke-width="2" stroke-dasharray="8 6" />
    <text :x="XB + 512" y="634" class="zs">ranks wait for each other; not to scale</text>
    <text x="1254" y="680" text-anchor="end" class="zs step-label">Step {{ c() + 1 }} of {{ N + 1 }}</text>
  </svg>
</template>

<style scoped>
.step-label { fill: var(--tb-mut); }
</style>
