<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// How one sample (clock + thread counters) is taken at an MPI boundary, old vs new.
// The method part is an illustration (not to scale); the measured part is measured.
// Sources (seanyeh77/ibtrace):
//   old cost 1,088 ns per MPI call: job 2128153, logs/mpi_hook_test/2128153/cost.txt
//     (counters 4,350 ns per iteration / 4 calls), docs/plan/MPI_HOOK_TEST_RESULTS.md section 4
//   new cost 99 ns: job 2129660 summary.txt, E3 cost
//   old largest window error 105,900 ns: job 2128153 poll run,
//     MPI_HOOK_TEST_RESULTS.md section 2 (task-clock definition)
//   new largest window error 364 ns: job 2129660 group A max, MPI_HOOK_TEST_RESULTS.md section 7
//   (old and new errors use slightly different on-CPU time definitions; the deck note says so)
// Props:
//   part   'all' (steps 0-3), 'method' (steps 0-2 only), 'measured' (step 0 labels, step 1 bars)
//   width  drawing width (1760 for the figure layout, 1264 beside the note column)
//   gloss  add the Chinese gloss next to each English label (when no note column explains them)
//   tiles  show the measured step as two before/after number pairs instead of bars
// Steps of the method: 0 old method, clock then read() syscall, a gap between the two reads.
// 1 an interrupt in the gap; clock and counters put it in different windows.
// 2 new method, rdtsc + rdpmc at one instant in user space. 3 measured (part 'all').
const props = defineProps({
  part: { type: String, default: 'all' },
  width: { type: Number, default: 1760 },
  gloss: { type: Boolean, default: false },
  tiles: { type: Boolean, default: false },
  sameJob: { type: Boolean, default: false }, // old values measured in the job of the new ones (2129660, same definitions)
})
const clk = useClicks('OvSample')
const N = computed(() => (props.part === 'all' ? 3 : props.part === 'method' ? 2 : 1))
const c = () => Math.min(clk.value, N.value)
const showMethod = props.part !== 'measured'
const MSTEP = props.part === 'measured' ? 1 : 3            // click at which the measured values appear
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
const g = (en, zh) => (props.gloss ? `${en} ${zh}` : en)
const names = computed(() => (props.part === 'measured' ? ['Measured', 'Measured'] : ['Old: two reads', 'Interrupt in the gap', 'New: same instant', 'Measured']))

const W = props.width
const X0 = props.gloss ? 270 : 200   // drawing area (left column holds labels)
const X1 = W - 30
const T1 = Math.round(X0 + 0.366 * (X1 - X0))   // old: clock read
const T2 = Math.round(X0 + 0.523 * (X1 - X0))   // old: counters read
const LH = 64
const OY = 44                        // old lane top
const WC = 128, WK = 180, WH = 40    // window rows: by clock, by counters
const NY = 334                       // new lane top
const COMP = '#adf0c7', MPI = '#6eea9e', GAP = '#e7e7e7'

// measured bars: each comparison has its own linear scale
const BW = X1 - X0 - 230
const BH = props.part === 'measured' ? 44 : 32
const top0 = props.part === 'measured' ? 60 : 470
const pitch = props.part === 'measured' ? 200 : 126
const comps = [
  { title: g('cost per MPI call', '每次 MPI 呼叫的成本'), top: top0, scale: 1200, scaleLabel: 'scale 0 to 1,200 ns', old: props.sameJob ? 1105 : 1088, nw: 99 },
  { title: g('largest window error, known-answer tests', '最大的窗口偏差'), top: top0 + pitch, scale: 120000, scaleLabel: 'scale 0 to 120,000 ns', old: props.sameJob ? 115259 : 105900, nw: 364 },
]
const fmt = (v) => v.toLocaleString('en-US') + ' ns'
const bw = (cp, v) => (c() >= MSTEP ? (v / cp.scale) * BW : 0)
const rowY = (cp, k) => cp.top + (k === 'old' ? 0 : BH + 8)
const delay = (i) => ({ transitionDelay: `${i * 90}ms` })
const showBars = props.part === 'measured' || (props.part === 'all' && !props.tiles)
const showTiles = props.part === 'all' && props.tiles
const TY = 470, TW = (X1 - 0 - 30) / 2
const H = props.part === 'method' ? 470 : props.part === 'measured' ? top0 + pitch + 2 * BH + 70 : showTiles ? 660 : 712
</script>

<template>
  <svg class="dg ovs" :viewBox="`-10 -10 ${W} ${H}`" :width="W" :height="H" :style="{ width: W + 'px' }">
    <template v-if="showMethod">
      <!-- ===== Old ===== -->
      <text x="0" :y="OY + 42" class="hd">Old</text>
      <rect :x="X0" :y="OY" :width="T1 - X0" :height="LH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
      <rect :x="T1" :y="OY" :width="T2 - T1" :height="LH" :fill="GAP" stroke="#1a1a1a" stroke-width="2" />
      <rect :x="T2" :y="OY" :width="X1 - T2" :height="LH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
      <text :x="(X0 + T1) / 2" :y="OY + 41" text-anchor="middle" class="lb">{{ g('compute', '計算') }}</text>
      <text :x="(T1 + T2) / 2" :y="OY + 41" text-anchor="middle" class="lb fd gapt" :class="{ hi: c() === 0 }" :style="{ opacity: c() >= 1 ? 0 : 1 }">{{ g('gap', '空隙') }}</text>
      <text :x="(T2 + X1) / 2" :y="OY + 41" text-anchor="middle" class="lb">MPI_Send</text>
      <!-- the two reads -->
      <line :x1="T1" :x2="T1" :y1="OY - 14" :y2="OY + LH + 10" class="mark" />
      <line :x1="T2" :x2="T2" :y1="OY - 14" :y2="OY + LH + 10" class="mark" />
      <text :x="T1 - 10" :y="OY - 18" text-anchor="end" class="lb">{{ g('clock', '時鐘') }}</text>
      <text :x="T2 + 10" :y="OY - 18" class="lb">{{ gloss ? 'counters 計數器 · read syscall' : 'counters (read syscall)' }}</text>

      <!-- step 1: interrupt drops into the gap -->
      <g class="drop" :style="{ opacity: c() >= 1 ? 1 : 0, transform: `translateY(${c() >= 1 ? 0 : -70}px)` }">
        <rect :x="T1 + 16" :y="OY + 8" :width="T2 - T1 - 32" :height="LH - 16" class="irq" :class="{ hi: c() === 1 }" />
        <text :x="(T1 + T2) / 2" :y="OY + 41" text-anchor="middle" class="lb irqt" :class="{ hi: c() === 1 }">{{ g('interrupt', '中斷') }}</text>
      </g>
      <!-- step 1: windows as the clock and as the counters see them -->
      <g class="fd" :style="on(1)">
        <text :x="X0 - 14" :y="WC + 29" text-anchor="end" class="lb">{{ g('by clock', '依時鐘') }}</text>
        <rect :x="X0" :y="WC" :width="T1 - X0" :height="WH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
        <rect :x="T1" :y="WC" :width="X1 - T1" :height="WH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
        <text :x="(X0 + T1) / 2" :y="WC + 29" text-anchor="middle" class="lb">{{ (gloss ? 'MPI 外' : 'outside MPI') }}</text>
        <text :x="(T2 + X1) / 2" :y="WC + 29" text-anchor="middle" class="lb">{{ (gloss ? 'MPI 內' : 'inside MPI') }}</text>

        <text :x="X0 - 14" :y="WK + 29" text-anchor="end" class="lb">{{ g('by counters', '依計數器') }}</text>
        <rect :x="X0" :y="WK" :width="T2 - X0" :height="WH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
        <rect :x="T2" :y="WK" :width="X1 - T2" :height="WH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
        <text :x="(X0 + T1) / 2" :y="WK + 29" text-anchor="middle" class="lb">{{ (gloss ? 'MPI 外' : 'outside MPI') }}</text>
        <text :x="(T2 + X1) / 2" :y="WK + 29" text-anchor="middle" class="lb">{{ (gloss ? 'MPI 內' : 'inside MPI') }}</text>

        <path :d="`M${T1 + 2},${WK + WH + 8} v12 H${T2 - 2} v-12`" class="brk" />
        <text :x="(T1 + T2) / 2" :y="WK + WH + 50" text-anchor="middle" class="lb">{{ g('counted on the wrong side', '算到錯的一邊') }}</text>
      </g>

      <!-- ===== New (step 2) ===== -->
      <g class="fd" :style="on(2)">
        <text x="0" :y="NY + 42" class="hd">New</text>
        <rect :x="X0" :y="NY" :width="T1 - X0" :height="LH" :fill="COMP" stroke="#1a1a1a" stroke-width="2" />
        <rect :x="T1" :y="NY" :width="X1 - T1" :height="LH" :fill="MPI" stroke="#1a1a1a" stroke-width="2" />
        <text :x="(X0 + T1) / 2" :y="NY + 41" text-anchor="middle" class="lb">{{ g('compute', '計算') }}</text>
        <text :x="(T2 + X1) / 2" :y="NY + 41" text-anchor="middle" class="lb">MPI_Send</text>
        <line :x1="T1" :x2="T1" :y1="NY - 14" :y2="NY + LH + 10" class="mark nmark" :class="{ hi: c() === 2 }" />
        <text :x="T1 - 10" :y="NY - 18" text-anchor="end" class="lb nlab" :class="{ hi: c() === 2 }">rdtsc + rdpmc</text>
        <text :x="T1 + 10" :y="NY - 18" class="lb">{{ gloss ? 'one instant 同一刻讀，no system call 不進 kernel' : (W < 1500 ? 'x86 instructions, no system call' : 'x86 instructions: read clock and counters, no system call') }}</text>
      </g>
    </template>

    <!-- ===== Measured as bars ===== -->
    <template v-if="showBars">
      <g v-for="(cp, j) in comps" :key="cp.title">
        <g class="fd" :style="on(part === 'measured' ? 0 : 3)">
          <text x="0" :y="cp.top - 12" class="hd2">{{ cp.title }}</text>
          <text :x="X1" :y="cp.top - 12" text-anchor="end" class="lb mut">{{ cp.scaleLabel }}</text>
          <text :x="X0 - 14" :y="rowY(cp, 'old') + BH / 2 + 9" text-anchor="end" class="lb">{{ g('Old', '舊') }}</text>
          <text :x="X0 - 14" :y="rowY(cp, 'new') + BH / 2 + 9" text-anchor="end" class="lb">{{ g('New', '新') }}</text>
          <line :x1="X0" :x2="X0" :y1="cp.top - 4" :y2="rowY(cp, 'new') + BH + 4" class="zero" />
        </g>
        <rect class="bar old" :x="X0" :y="rowY(cp, 'old')" :height="BH" :style="{ width: `${bw(cp, cp.old)}px`, ...delay(2 * j) }" />
        <rect class="bar new" :x="X0" :y="rowY(cp, 'new')" :height="BH" :style="{ width: `${bw(cp, cp.nw)}px`, ...delay(2 * j + 1) }" />
        <g class="mv" :style="{ transform: `translateX(${X0 + bw(cp, cp.old) + 12}px)`, opacity: c() >= MSTEP ? 1 : 0, ...delay(2 * j) }">
          <text x="0" :y="rowY(cp, 'old') + BH / 2 + 9" class="val">{{ fmt(cp.old) }}</text>
        </g>
        <g class="mv" :style="{ transform: `translateX(${X0 + bw(cp, cp.nw) + 12}px)`, opacity: c() >= MSTEP ? 1 : 0, ...delay(2 * j + 1) }">
          <text x="0" :y="rowY(cp, 'new') + BH / 2 + 9" class="val nv">{{ fmt(cp.nw) }}</text>
        </g>
      </g>
    </template>

    <!-- ===== Measured as before/after pairs ===== -->
    <template v-if="showTiles">
      <g v-for="(cp, j) in comps" :key="'t' + j" class="fd" :style="{ ...on(3), ...delay(2 * j) }">
        <rect :x="j * (TW + 30)" :y="TY" :width="TW" height="130" class="tile" />
        <text :x="j * (TW + 30) + 24" :y="TY + 40" class="hd2">{{ j === 0 ? 'cost per MPI call' : 'largest window error' }}</text>
        <text :x="j * (TW + 30) + 24" :y="TY + 100" class="big old">{{ fmt(cp.old) }}</text>
        <text :x="j * (TW + 30) + TW - 24" :y="TY + 100" text-anchor="end" class="big nv">{{ fmt(cp.nw) }}</text>
        <path :d="`M${j * (TW + 30) + TW / 2 - 30},${TY + 90} h52 m-12,-10 l12,10 l-12,10`" class="arw" />
      </g>
    </template>

    <text :x="X1" :y="H - 16" text-anchor="end" class="lb mut">Step {{ c() + 1 }} of {{ N + 1 }}&#160;&#160;{{ names[c()] }}</text>
  </svg>
</template>

<style scoped>
.ovs { height: auto; }
.ovs text { fill: #1a1a1a; font-family: var(--tb-sans); }
.ovs .hd { font-size: 30px; font-weight: 700; }
.ovs .hd2 { font-size: 26px; font-weight: 600; }
.ovs .lb { font-size: 24px; }
.ovs .big { font-size: 40px; font-weight: 700; font-variant-numeric: tabular-nums; }
.ovs .big.old { fill: #6d645a; }
.ovs .gapt.hi { fill: var(--accent-text); font-weight: 600; }
.ovs .mut { fill: var(--tb-mut); }
.mark { stroke: #1a1a1a; stroke-width: 4; transition: stroke var(--mo-fade) var(--mo-ease); }
.nmark.hi { stroke: var(--accent); stroke-width: 5; }
.ovs .nlab.hi { fill: var(--accent-text); font-weight: 600; }
.brk { fill: none; stroke: #333333; stroke-width: 2; }
.zero { stroke: #1a1a1a; stroke-width: 2; }
.tile { fill: #ffffff; stroke: #1a1a1a; stroke-width: 2; }
.arw { fill: none; stroke: #1a1a1a; stroke-width: 3; }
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
.ovs .big.nv { fill: var(--accent-text); }
</style>
