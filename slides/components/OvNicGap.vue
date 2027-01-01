<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview deck: BT with fewer NICs, run time saved as measured without and with the tracer, and as predicted.
// Measured: differences of the medians in docs/model/V6_EVAL_RUNS.csv in seanyeh77/ibtrace (10 runs without the tracer,
// 3 with it): 626.4 and 363.6 ms for 8 to 4 NICs, 760.9 and 565.0 ms for 8 to 2.
// Predicted: 501.5 and 615.8 ms (model v6, docs/model/V6_EVAL.md section 3). The gaps are the differences of the rounded values.
// Step 0: both measured values. 1: the predicted one and the two gaps. 2: 8 to 2 NICs. 3: the error, and how much of the prediction was measured
// in a trial start (400.5 and 566.1 ms, rail5.json) instead of computed from the trace.
const s = useClicks('OvNicGap')
const X0 = 150, K = 1.05, H = 50, STEP = 64
const groups = [
  { at: 0, y: 40, h: 'BT, from 8 to 4 NICs: run time saved', off: 626, on: 364, p: 501 },
  { at: 2, y: 330, h: 'BT, from 8 to 2 NICs: run time saved', off: 761, on: 565, p: 616 },
].map((g) => ({ ...g, ry: [0, 1, 2].map((i) => g.y + 18 + i * STEP) }))
const on = (n) => ({ opacity: s.value >= n ? 1 : 0 })
</script>

<template>
  <svg class="dg ovng" viewBox="-2 -2 1268 712" width="1268" height="712">
    <g v-for="g in groups" :key="g.at" class="fade" :style="on(g.at)">
      <text :x="X0" :y="g.y" class="cap">{{ g.h }}</text>
      <text x="0" :y="g.ry[0] + 33" class="lab">tracer off</text>
      <rect :x="X0" :y="g.ry[0]" :width="g.off * K" :height="H" class="bx prog" />
      <text :x="X0 + 16" :y="g.ry[0] + 33" class="lab">{{ g.off }} ms</text>
      <text x="0" :y="g.ry[2] + 33" class="lab">tracer on</text>
      <rect :x="X0" :y="g.ry[2]" :width="g.on * K" :height="H" class="bx add" />
      <text :x="X0 + 16" :y="g.ry[2] + 33" class="lab">{{ g.on }} ms</text>
      <g class="fade" :style="on(Math.max(1, g.at))">
        <text x="0" :y="g.ry[1] + 33" class="lab">predicted</text>
        <rect :x="X0" :y="g.ry[1]" :width="g.p * K" :height="H" class="bx pred" />
        <text :x="X0 + 16" :y="g.ry[1] + 33" class="lab">{{ g.p }} ms</text>
        <line class="gd" :x1="X0 + g.p * K" :x2="X0 + g.p * K" :y1="g.ry[1] + H" :y2="g.ry[2] + H" />
        <line class="gd" :x1="X0 + g.off * K" :x2="X0 + g.off * K" :y1="g.ry[0] + H" :y2="g.ry[1] + H" />
        <rect :x="X0 + g.p * K" :y="g.ry[1] + 6" :width="(g.off - g.p) * K" :height="H - 12" class="gap" />
        <rect :x="X0 + g.on * K" :y="g.ry[2] + 6" :width="(g.p - g.on) * K" :height="H - 12" class="gap" />
        <text :x="X0 + g.off * K + 16" :y="g.ry[1] + 34" class="ns">{{ g.off - g.p }} ms too low</text>
        <text :x="X0 + g.p * K + 16" :y="g.ry[2] + 34" class="ns">{{ g.p - g.on }} ms too high</text>
      </g>
    </g>
    <g class="fade" :style="on(3)">
      <text x="0" y="628" class="ns">error</text>
      <text :x="X0" y="628" class="lab">19–20 % too low, compared with the runs without the tracer</text>
      <text x="0" y="676" class="ns">source</text>
      <text :x="X0" y="676" class="lab">mostly measured in a trial start: 400 of 501 ms, and 566 of 616 ms</text>
    </g>
  </svg>
</template>

<style scoped>
.ovng { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.ns { font-size: 26px; font-weight: 600; fill: var(--tb-teal); }
.bx { stroke: #1a1a1a; stroke-width: 2; }
.prog { fill: #e7e7e7; }
.add { fill: #adf0c7; }
.pred { fill: #ffffff; stroke: var(--tb-teal); stroke-width: 4; }
.gap { fill: none; stroke: var(--tb-teal); stroke-width: 2; stroke-dasharray: 8 6; }
.gd { stroke: #333333; stroke-width: 2; stroke-dasharray: 4 6; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
