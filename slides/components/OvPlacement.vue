<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview slide 2: MG run time under three rank placements on 創進一號.
// One compute node: 8 NUMA nodes (SNC4), 14 cores each; the NIC (mlx5_0) is on NUMA node 1.
// Relative time T / T(default) = 1 - gain, gain from summary.json in seanyeh77/ibtrace:
//   spread, map_ldom:0-7 (2 ranks per NUMA node): gain 0.600, logs/e1p2/e1p2-freeze-20261127/mg/2084235
//   near the NIC, ranks 0-13 on CPUs 14-27 (node 1), 14-15 on CPUs 28-29 (node 2): gain -0.5523,
//     logs/e1/e1-freeze-20261126c/mg/2083258 (A2 vs A0); binding from docs/plan/E1_PART2_DRAFT.md
// Each placement is compared with the default of its own job (4 nodes x 16 ranks).
// Step 0: not bound. Step 1: spread. Step 2: near the NIC.
const props = defineProps({
  diagram: { type: Boolean, default: true },
  bars: { type: Boolean, default: true },
  result: { type: Boolean, default: false }, // the change in run time as two lines of text under the diagram
  still: { type: Number, default: null }, // show this step and ignore clicks
})
const clk = useClicks('OvPlacement:' + props.diagram + props.bars + props.still)
const step = computed(() => (props.still ?? clk.value))

const BX = 150, BW = 128, BG = 10
const boxX = (i) => BX + i * (BW + BG)
const NY = 130, NH = 170
const slot = (node, s) => ({ x: boxX(node) + 22 + (s % 4) * 28, y: NY + 58 + Math.floor(s / 4) * 28 })

const ranks = Array.from({ length: 16 }, (_, k) => k)
const pos = (k) => {
  if (step.value <= 0) return { x: 190 + k * 68, y: 70 }
  if (step.value === 1) return slot(k % 8, Math.floor(k / 8))
  return k < 14 ? slot(1, k) : slot(2, k - 14)
}

const DH = props.diagram ? 390 : 0
const rows = [
  { label: 'default, not bound', rel: 1.0, val: '1.00×' },
  { label: 'spread, 2 per node', rel: 0.4, val: '0.40×, 60.0 % less' },
  { label: 'near the NIC, 14 in node 1', rel: 1.5523, val: '1.55×, 55.2 % more' },
]
const X0 = 420, K = 420
const ry = (i) => DH + 70 + i * 76
const H = computed(() => DH + (props.bars ? 70 + 3 * 76 + 10 : 0) + (props.result ? 150 : 0))
const results = [
  { at: 1, l: 'spread, 2 ranks per NUMA node', v: '60.0 % less time than the default' },
  { at: 2, l: 'crowded at the NIC, 14 in node 1', v: '55.2 % more time than the default' },
]
const barOn = (i) => step.value >= i
</script>

<template>
  <svg class="dg ovpl" :viewBox="`-10 -10 1274 ${H + 10}`" width="1264" :height="H">
    <g v-if="diagram">
      <text x="0" y="16" class="hd">One compute node: 8 NUMA nodes, 14 cores each</text>
      <text x="0" y="78" class="lab">not bound</text>
      <rect x="150" y="44" width="1094" height="52" class="strip" :style="{ opacity: step <= 0 ? 1 : 0.25 }" />
      <text x="0" :y="NY + 92" class="lab">NUMA nodes</text>
      <g v-for="i in 8" :key="i">
        <rect :x="boxX(i - 1)" :y="NY" :width="BW" :height="NH" class="nbox" :class="{ nic: i === 2 }" />
        <text :x="boxX(i - 1) + 12" :y="NY + 32" class="nlab">node {{ i - 1 }}</text>
      </g>
      <line :x1="boxX(1) + BW / 2" :x2="boxX(1) + BW / 2" :y1="NY + NH" :y2="NY + NH + 22" class="wire" />
      <rect :x="boxX(1) + 14" :y="NY + NH + 22" :width="BW - 28" height="40" class="nicbox" />
      <text :x="boxX(1) + BW / 2" :y="NY + NH + 50" text-anchor="middle" class="niclab">NIC</text>
      <circle v-for="k in ranks" :key="k" r="11" class="rk"
        :style="{ transform: `translate(${pos(k).x}px, ${pos(k).y}px)`, transitionDelay: `${k * 30}ms` }" />
      <text x="1244" y="16" text-anchor="end" class="leg"><tspan class="legdot">●</tspan> one rank</text>
    </g>

    <g v-if="result">
      <g v-for="(r, i) in results" :key="r.at" class="row" :style="{ opacity: step >= r.at ? 1 : 0 }">
        <text x="0" :y="DH + 50 + i * 64" class="res">{{ r.l }}</text>
        <text x="520" :y="DH + 50 + i * 64" class="res num" :class="{ cur: step === r.at }">{{ r.v }}</text>
      </g>
    </g>

    <g v-if="bars">
      <text x="0" :y="DH + 24" class="hd">MG run time, relative to the default</text>
      <line :x1="X0 + K" :x2="X0 + K" :y1="DH + 40" :y2="ry(2) + 50" class="one" />
      <g v-for="(r, i) in rows" :key="i" :style="{ opacity: barOn(i) ? 1 : 0 }" class="row">
        <text :x="X0 - 20" :y="ry(i) + 30" text-anchor="end" class="lab">{{ r.label }}</text>
        <rect :x="X0" :y="ry(i)" :height="44" class="bar" :class="{ cur: i > 0 && i === Math.min(step, 2) }"
          :style="{ width: `${barOn(i) ? r.rel * K : 0}px` }" />
        <text :x="X0 + r.rel * K + 16" :y="ry(i) + 31" class="val" :class="{ cur: i > 0 && i === Math.min(step, 2) }">{{ r.val }}</text>
      </g>
    </g>
  </svg>
</template>

<style scoped>
.ovpl { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.lab { font-size: 24px; fill: var(--tb-ink); }
.leg { font-size: 24px; fill: var(--tb-mut); }
.legdot { fill: var(--tb-teal); }
.strip { fill: none; stroke: #66707c; stroke-width: 2; stroke-dasharray: 8 6; transition: opacity var(--mo-fade) var(--mo-ease); }
.nbox { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; }
.nbox.nic { fill: #adf0c7; }
.nlab { font-size: 24px; fill: var(--tb-ink); }
.wire { stroke: #1a1a1a; stroke-width: 2; }
.nicbox { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 1.5; }
.niclab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.rk { fill: var(--tb-teal); stroke: #ffffff; stroke-width: 2;
  transition: transform var(--mo-move) var(--mo-ease); }
.res { font-size: 32px; fill: var(--tb-ink); }
.res.num { font-weight: 600; transition: fill var(--mo-fade) var(--mo-ease); }
.res.num.cur { fill: var(--tb-teal); }
.one { stroke: #1a1a1a; stroke-width: 1.5; stroke-dasharray: 6 6; }
.row { transition: opacity var(--mo-fade) var(--mo-ease); }
.bar { fill: #aeacac; transition: width var(--mo-move) var(--mo-ease), fill var(--mo-fade) var(--mo-ease); }
.bar.cur { fill: var(--tb-teal); }
.val { font-size: 24px; font-weight: 600; fill: var(--tb-mut); font-variant-numeric: tabular-nums; }
.val.cur { fill: var(--tb-teal); }
</style>
