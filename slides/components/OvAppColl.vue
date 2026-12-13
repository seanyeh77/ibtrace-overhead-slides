<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: OSU collective benchmarks, illustration only (4 ranks shown).
// osu_allreduce / osu_alltoall measure MPI_Allreduce / MPI_Alltoall latency over many iterations
// (https://mvapich.cse.ohio-state.edu/benchmarks/). Sizes used in E1: allreduce 4 MB x 200,
// alltoall 1 MiB x 200 (docs/plan/E1_FREEZE_DRAFT.md in seanyeh77/ibtrace).
// allreduce: step 0 one vector per rank, 1 the vectors are summed, 2 every rank gets the sum,
// 3 repeated. alltoall: step 0 each rank has one block per destination, 1 blocks move
// (a transpose), 2 every rank holds one block from every rank, 3 repeated.
const props = defineProps({ kind: { type: String, default: 'allreduce' } })
const clk = useClicks('OvAppColl:' + props.kind)
const s = computed(() => clk.value)
const ranks = [0, 1, 2, 3]
const RY = (i) => 40 + i * 110
const H = 100
// The rank labels are the same on the allreduce and alltoall slides: they carry one view-transition-name,
// so they stay put while the rest of the slide moves (an SVG child cannot be captured, hence the
// foreignObject holding its own <svg>). Named only in the main slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-coll-ranks; view-transition-class: ov-shared' : ''))
const LX = 0, LY = RY(0), LW = 120, LH = RY(3) + H - RY(0)

// allreduce geometry
const VX = 200, VW = 360, SX = 840, SY = RY(1) + 55
const toSum = (i) => (s.value >= 1 ? { transform: `translate(${SX - VX}px, ${SY - RY(i)}px)`, opacity: 0 } : { transform: 'translate(0,0)', opacity: 1 })
const back = (i) => (s.value >= 2 ? { transform: 'translate(0,0)', opacity: 1 } : { transform: `translate(${SX - VX}px, ${SY - RY(i)}px)`, opacity: 0 })

// alltoall geometry
const BW = 150, BG = 16, BX = 200
const bx = (j) => BX + j * (BW + BG)
const blocks = []
for (const i of ranks) for (const j of ranks) blocks.push({ i, j })
const bpos = (b) => (s.value >= 1 ? { x: bx(b.i), y: RY(b.j) } : { x: bx(b.j), y: RY(b.i) })
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 520" width="1264" height="510">
    <foreignObject :x="LX" :y="LY" :width="LW" :height="LH" class="vt-fo">
      <div class="vt-box" :style="vt">
        <svg :viewBox="`${LX} ${LY} ${LW} ${LH}`" :width="LW" :height="LH" class="vt-svg">
          <text v-for="i in ranks" :key="'r' + i" x="0" :y="RY(i) + H / 2 + 9" class="lab">rank {{ i }}</text>
        </svg>
      </div>
    </foreignObject>

    <g v-if="kind === 'allreduce'">
      <rect v-for="i in ranks" :key="'o' + i" :x="VX" :y="RY(i)" :width="VW" :height="H" class="slot" />
      <g v-for="i in ranks" :key="'v' + i" class="mv" :style="toSum(i)">
        <rect :x="VX" :y="RY(i)" :width="VW" :height="H" class="vec" />
        <text :x="VX + VW / 2" :y="RY(i) + H / 2 + 9" text-anchor="middle" class="in">vector of rank {{ i }}</text>
      </g>
      <g class="fade" :style="{ opacity: s >= 1 ? 1 : 0 }">
        <rect :x="SX" :y="SY" :width="VW" :height="H" class="sum" />
        <text :x="SX + VW / 2" :y="SY + H / 2 + 9" text-anchor="middle" class="in">sum of all 4</text>
      </g>
      <g v-for="i in ranks" :key="'b' + i" class="mv" :style="back(i)">
        <rect :x="VX" :y="RY(i)" :width="VW" :height="H" class="sum" />
        <text :x="VX + VW / 2" :y="RY(i) + H / 2 + 9" text-anchor="middle" class="in">sum of all 4</text>
      </g>
      <text x="1254" y="460" text-anchor="end" class="em fade" :style="{ opacity: s >= 3 ? 1 : 0 }">4 MB vectors, 200 times</text>
    </g>

    <g v-else>
      <g v-for="(b, k) in blocks" :key="k" class="mv" :style="{ transform: `translate(${bpos(b).x}px, ${bpos(b).y}px)`, transitionDelay: `${(b.i + b.j) * 60}ms` }">
        <rect x="0" y="0" :width="BW" :height="H" class="blk" :class="{ got: s >= 2 }" />
        <text :x="BW / 2" :y="H / 2 + 9" text-anchor="middle" class="in">{{ b.i }} to {{ b.j }}</text>
      </g>
      <text x="1254" y="70" text-anchor="end" class="cap fade" :style="{ opacity: s >= 2 ? 1 : 0 }">each rank holds</text>
      <text x="1254" y="102" text-anchor="end" class="cap fade" :style="{ opacity: s >= 2 ? 1 : 0 }">one block from every rank</text>
      <text x="1254" y="460" text-anchor="end" class="em fade" :style="{ opacity: s >= 3 ? 1 : 0 }">1 MiB messages, 200 times</text>
    </g>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.in { font-size: 24px; fill: var(--tb-ink); }
.slot { fill: none; stroke: #aeacac; stroke-width: 1.5; stroke-dasharray: 8 6; }
.vec { fill: #adf0c7; stroke: #1a1a1a; stroke-width: 1.5; }
.sum { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 1.5; }
.blk { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.blk.got { fill: #6eea9e; }
.mv { transition: transform var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
