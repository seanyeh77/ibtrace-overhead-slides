<script setup>
import { useClicks } from '../utils/clicks.js'

// How one sample (clock + thread counters) is taken at an MPI boundary, old vs new.
// Steps 0-2 are an illustration (not to scale); step 3 is measured.
// Sources (seanyeh77/ibtrace):
//   old cost 1,088 ns per MPI call: job 2128153, logs/mpi_hook_test/2128153/cost.txt
//     (counters 4,350 ns per iteration / 4 calls), docs/plan/MPI_HOOK_TEST_RESULTS.md section 4
//   new cost 99 ns: job 2129660 summary.txt, E3 cost
//   old largest window error 105,900 ns: job 2128153 poll run,
//     MPI_HOOK_TEST_RESULTS.md section 2 (task-clock definition)
//   new largest window error 364 ns: job 2129660 group A max, MPI_HOOK_TEST_RESULTS.md section 7
//   (old and new errors use slightly different on-CPU time definitions; the deck note says so)
// Step 0: old method, clock then read() syscall, a gap between the two reads.
// Step 1: an interrupt in the gap; clock and counters put it in different windows.
// Step 2: new method, rdtsc + rdpmc at one instant in user space.
// Step 3: measured cost per call and largest window error, old vs new.
const clk = useClicks('OvSample')
const N = 3
const c = () => Math.min(clk.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
const names = ['Old: two reads', 'Interrupt in the gap', 'New: same instant', 'Measured']

const X0 = 200, X1 = 1730            // drawing area (left column holds labels)
const T1 = 760, T2 = 1000            // old: clock read, counters read
const LH = 64
const OY = 44                        // old lane top
const WC = 128, WK = 180, WH = 40    // window rows: by clock, by counters
const NY = 334                       // new lane top
const COMP = '#adf0c7', MPI = '#6eea9e', GAP = '#e7e7e7'

// measured bars: each comparison has its own linear scale
const BW = 1300
const BH = 32
const comps = [
  { title: 'cost per MPI call', top: 470, scale: 1100, scaleLabel: 'scale 0 to 1,100 ns', old: 1088, nw: 99 },
  { title: 'largest window error, poll test', top: 596, scale: 110000, scaleLabel: 'scale 0 to 110,000 ns', old: 105900, nw: 364 },
]
const fmt = (v) => v.toLocaleString('en-US') + ' ns'
const bw = (cp, v) => (c() >= 3 ? (v / cp.scale) * BW : 0)
const rowY = (cp, k) => cp.top + (k === 'old' ? 0 : BH + 8)
const delay = (i) => ({ transitionDelay: `${i * 90}ms` })
</script>

<template>
  <svg class="dg ovs" viewBox="-10 -10 1760 712" width="1760" height="712">
    <!-- ===== Old ===== -->
    <text x="0" :y="OY + 42" class="hd">Old</text>
    <rect :x="X0" :y="OY" :width="T1 - X0" :height="LH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
    <rect :x="T1" :y="OY" :width="T2 - T1" :height="LH" :fill="GAP" stroke="#1a1a1a" stroke-width="2" />
    <rect :x="T2" :y="OY" :width="X1 - T2" :height="LH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
    <text :x="(X0 + T1) / 2" :y="OY + 41" text-anchor="middle" class="lb">compute</text>
    <text :x="(T1 + T2) / 2" :y="OY + 41" text-anchor="middle" class="lb fd gapt" :class="{ hi: c() === 0 }" :style="{ opacity: c() >= 1 ? 0 : 1 }">gap</text>
    <text :x="(T2 + X1) / 2" :y="OY + 41" text-anchor="middle" class="lb">MPI_Send</text>
    <!-- the two reads -->
    <line :x1="T1" :x2="T1" :y1="OY - 14" :y2="OY + LH + 10" class="mark" />
    <line :x1="T2" :x2="T2" :y1="OY - 14" :y2="OY + LH + 10" class="mark" />
    <text :x="T1 - 10" :y="OY - 18" text-anchor="end" class="lb">clock</text>
    <text :x="T2 + 10" :y="OY - 18" class="lb">counters (read syscall)</text>

    <!-- step 1: interrupt drops into the gap -->
    <g class="drop" :style="{ opacity: c() >= 1 ? 1 : 0, transform: `translateY(${c() >= 1 ? 0 : -70}px)` }">
      <rect :x="T1 + 24" :y="OY + 8" :width="T2 - T1 - 48" :height="LH - 16" class="irq" :class="{ hi: c() === 1 }" />
      <text :x="(T1 + T2) / 2" :y="OY + 41" text-anchor="middle" class="lb irqt" :class="{ hi: c() === 1 }">interrupt</text>
    </g>
    <!-- step 1: windows as the clock and as the counters see them -->
    <g class="fd" :style="on(1)">
      <text :x="X0 - 14" :y="WC + 29" text-anchor="end" class="lb">by clock</text>
      <rect :x="X0" :y="WC" :width="T1 - X0" :height="WH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
      <rect :x="T1" :y="WC" :width="X1 - T1" :height="WH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
      <text :x="(X0 + T1) / 2" :y="WC + 29" text-anchor="middle" class="lb">outside MPI</text>
      <text :x="(T2 + X1) / 2" :y="WC + 29" text-anchor="middle" class="lb">inside MPI</text>

      <text :x="X0 - 14" :y="WK + 29" text-anchor="end" class="lb">by counters</text>
      <rect :x="X0" :y="WK" :width="T2 - X0" :height="WH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
      <rect :x="T2" :y="WK" :width="X1 - T2" :height="WH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
      <text :x="(X0 + T1) / 2" :y="WK + 29" text-anchor="middle" class="lb">outside MPI</text>
      <text :x="(T2 + X1) / 2" :y="WK + 29" text-anchor="middle" class="lb">inside MPI</text>

      <path :d="`M${T1 + 2},${WK + WH + 8} v12 H${T2 - 2} v-12`" class="brk" />
      <text :x="(T1 + T2) / 2" :y="WK + WH + 50" text-anchor="middle" class="lb">counted on the wrong side</text>
    </g>

    <!-- ===== New (step 2) ===== -->
    <g class="fd" :style="on(2)">
      <text x="0" :y="NY + 42" class="hd">New</text>
      <rect :x="X0" :y="NY" :width="T1 - X0" :height="LH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
      <rect :x="T1" :y="NY" :width="X1 - T1" :height="LH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
      <text :x="(X0 + T1) / 2" :y="NY + 41" text-anchor="middle" class="lb">compute</text>
      <text :x="(T2 + X1) / 2" :y="NY + 41" text-anchor="middle" class="lb">MPI_Send</text>
      <line :x1="T1" :x2="T1" :y1="NY - 14" :y2="NY + LH + 10" class="mark nmark" :class="{ hi: c() === 2 }" />
      <text :x="T1 - 10" :y="NY - 18" text-anchor="end" class="lb nlab" :class="{ hi: c() === 2 }">rdtsc + rdpmc</text>
      <text :x="T1 + 10" :y="NY - 18" class="lb">one instant, user space, no system call</text>
    </g>

    <!-- ===== Measured (step 3) ===== -->
    <g v-for="(cp, j) in comps" :key="cp.title">
      <g class="fd" :style="on(3)">
        <text x="0" :y="cp.top - 12" class="hd2">{{ cp.title }}</text>
        <text :x="X1" :y="cp.top - 12" text-anchor="end" class="lb mut">{{ cp.scaleLabel }}</text>
        <text :x="X0 - 14" :y="rowY(cp, 'old') + 25" text-anchor="end" class="lb">Old</text>
        <text :x="X0 - 14" :y="rowY(cp, 'new') + 25" text-anchor="end" class="lb">New</text>
        <line :x1="X0" :x2="X0" :y1="cp.top - 4" :y2="rowY(cp, 'new') + BH + 4" class="zero" />
      </g>
      <rect class="bar old" :x="X0" :y="rowY(cp, 'old')" :height="BH" :style="{ width: `${bw(cp, cp.old)}px`, ...delay(2 * j) }" />
      <rect class="bar new" :x="X0" :y="rowY(cp, 'new')" :height="BH" :style="{ width: `${bw(cp, cp.nw)}px`, ...delay(2 * j + 1) }" />
      <g class="mv" :style="{ transform: `translateX(${X0 + bw(cp, cp.old) + 12}px)`, opacity: c() >= 3 ? 1 : 0, ...delay(2 * j) }">
        <text x="0" :y="rowY(cp, 'old') + 25" class="val">{{ fmt(cp.old) }}</text>
      </g>
      <g class="mv" :style="{ transform: `translateX(${X0 + bw(cp, cp.nw) + 12}px)`, opacity: c() >= 3 ? 1 : 0, ...delay(2 * j + 1) }">
        <text x="0" :y="rowY(cp, 'new') + 25" class="val nv">{{ fmt(cp.nw) }}</text>
      </g>
    </g>

    <text :x="X1" y="696" text-anchor="end" class="lb mut">Step {{ c() + 1 }} of {{ N + 1 }}&#160;&#160;{{ names[c()] }}</text>
  </svg>
</template>

<style scoped>
.ovs { width: 1760px; height: auto; }
.ovs text { fill: #1a1a1a; font-family: var(--tb-sans); }
.ovs .hd { font-size: 30px; font-weight: 700; }
.ovs .hd2 { font-size: 26px; font-weight: 600; }
.ovs .lb { font-size: 24px; }
.ovs .gapt.hi { fill: var(--accent-text); font-weight: 600; }
.ovs .mut { fill: var(--tb-mut); }
.mark { stroke: #1a1a1a; stroke-width: 4; transition: stroke var(--mo-fade) var(--mo-ease); }
.nmark.hi { stroke: var(--accent); stroke-width: 5; }
.ovs .nlab.hi { fill: var(--accent-text); font-weight: 600; }
.brk { fill: none; stroke: #333333; stroke-width: 2; }
.zero { stroke: #1a1a1a; stroke-width: 2; }
.irq { fill: #aeacac; stroke: #1a1a1a; stroke-width: 2; transition: fill var(--mo-fade) var(--mo-ease); }
.irq.hi { fill: var(--accent); }
.ovs .irqt.hi { fill: #ffffff; font-weight: 600; }
.fd { transition: opacity var(--mo-fade) var(--mo-ease); }
.drop { transition: opacity var(--mo-fade) var(--mo-ease), transform var(--mo-move) var(--mo-ease); }
.bar { stroke: none; transition: width var(--mo-move) var(--mo-ease); }
.bar.old { fill: #aeacac; }
.bar.new { fill: var(--accent); }
.mv { transition: transform var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.ovs .val { font-size: 24px; font-weight: 600; font-variant-numeric: tabular-nums; }
.ovs .val.nv { fill: var(--accent-text); }
</style>
