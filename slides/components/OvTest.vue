<script setup>
import { useClicks } from '../utils/clicks.js'

// Overview deck: why the prediction is tested with a cause we add ourselves. The bar lengths are an
// example only (the slide explains the method); the measured savings are on the slides of the six changes.
// Step 0: run A, slowed on purpose. 1: run B, the cause moved away. 2: the difference is the true saving.
// 3: the model reads the trace of run A only; its saving is drawn back from the end of A, on the same scale.
const clk = useClicks('OvTest')
const A = 1300, B = 950, PRED = 280
const X0 = 160, K = 0.76, BH = 76, Y = [48, 206, 364]
const xa = X0 + A * K, xb = X0 + B * K, xp = X0 + (A - PRED) * K
const on = (n) => ({ opacity: clk.value >= n ? 1 : 0 })
</script>

<template>
  <svg class="dg ovts" viewBox="-2 -2 1266 540" width="1266" height="540">
    <text :x="X0" :y="Y[0] - 16" class="cap">an empty loop on the core of rank 1</text>
    <text x="0" :y="Y[0] + BH / 2 + 9" class="lab">before</text>
    <rect :x="X0" :y="Y[0]" :width="A * K" :height="BH" class="bx slow" />

    <g class="fade" :style="on(1)">
      <text :x="X0" :y="Y[1] - 16" class="cap">the same run, the loop moved to the next core</text>
      <text x="0" :y="Y[1] + BH / 2 + 9" class="lab">after</text>
      <rect :x="X0" :y="Y[1]" :width="B * K" :height="BH" class="bx fast" />
    </g>
    <g class="fade" :style="on(2)">
      <line :x1="xa" :x2="xa" :y1="Y[0] + BH" :y2="Y[1] + BH" class="cut" />
      <rect :x="xb" :y="Y[1]" :width="xa - xb" :height="BH" class="bx gap" />
      <text :x="(xa + xb) / 2" :y="Y[1] + BH / 2 + 9" text-anchor="middle" class="lab">saved</text>
      <text :x="xa" :y="Y[1] + BH + 32" text-anchor="end" class="key">true saving, measured</text>
    </g>
    <g class="fade" :style="on(3)">
      <text :x="X0" :y="Y[2] - 16" class="cap">the model does not see the run after the change</text>
      <text x="0" :y="Y[2] + BH / 2 + 9" class="lab">model</text>
      <line :x1="xa" :x2="xa" :y1="Y[1] + BH + 44" :y2="Y[2] + BH" class="cut" />
      <rect :x="X0" :y="Y[2]" :width="xp - X0" :height="BH" class="bx est" />
      <rect :x="xp" :y="Y[2]" :width="xa - xp" :height="BH" class="bx gap" />
      <text :x="(xa + xp) / 2" :y="Y[2] + BH / 2 + 9" text-anchor="middle" class="lab">saved</text>
      <text :x="xa" :y="Y[2] + BH + 36" text-anchor="end" class="key">predicted saving</text>
    </g>
  </svg>
</template>

<style scoped>
.ovts { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.key { font-size: 26px; font-weight: 600; fill: var(--tb-teal); }
.bx { stroke: #1a1a1a; stroke-width: 2; }
.slow { fill: #e7e7e7; }
.fast { fill: #adf0c7; }
.est { fill: #ffffff; stroke-dasharray: 8 6; }
.gap { fill: #6eea9e; }
.cut { stroke: #333333; stroke-width: 2; stroke-dasharray: 6 6; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
