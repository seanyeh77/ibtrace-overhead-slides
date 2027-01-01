<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview deck: AtCritical with the same motion as the other overview animations
// (bars resize, the end line slides, labels fade). Illustration, made-up lengths.
// Each bar is one rank's own time inside one allreduce call; the call ends when the slowest finishes.
// Click 1: rank 1 gets faster, but rank 2 is still the slowest, so the gain is 0.
// Click 2: rank 2 gets 40 faster, but rank 1 now sets the end, so the gain is 25.
const clk = useClicks('OvCritical')
const base = [60, 75, 100, 70]
const X0 = 150, K = 8
const ry = (i) => 60 + i * 95
const now = computed(() => {
  const c = clk.value
  if (c === 1) return [60, 50, 100, 70]
  if (c >= 2) return [60, 75, 60, 70]
  return base
})
const mx = computed(() => Math.max(...now.value))
const endX = computed(() => X0 + mx.value * K)
const gain = (k) => ({ opacity: clk.value === k ? 1 : 0 })
</script>

<template>
  <svg class="dg ovcr" viewBox="0 0 1140 470" width="1140" height="470">
    <g v-for="(b, i) in base" :key="i">
      <text x="0" :y="ry(i) + 38" class="l">Rank {{ i }}</text>
      <rect :x="X0" :y="ry(i)" :width="b * K" height="60" class="was" :style="{ opacity: now[i] < b ? 1 : 0 }" />
      <rect :x="X0" :y="ry(i)" height="60" class="bar" :class="{ slow: now[i] === mx }" :style="{ width: `${now[i] * K}px` }" />
    </g>
    <text :x="X0 + 52 * K" :y="ry(1) + 38" class="l fade" :style="gain(1)">25 less</text>
    <text :x="X0 + 80 * K" :y="ry(2) + 38" class="l fade" :style="gain(2)">40 less</text>
    <g class="mv" :style="{ transform: `translateX(${endX}px)` }">
      <text x="0" y="30" text-anchor="middle" class="s">call ends</text>
      <line x1="0" x2="0" y1="42" y2="450" class="end" />
    </g>
    <text x="980" :y="ry(1) + 38" class="t fade" :style="gain(1)">gain 0</text>
    <text x="980" :y="ry(2) + 38" class="t fade" :style="gain(2)">gain 25</text>
  </svg>
</template>

<style scoped>
.ovcr { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.l { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.s { font-size: 24px; fill: var(--tb-ink); font-family: var(--tb-mono); }
.t { font-size: 28px; font-weight: 600; fill: var(--tb-teal); font-family: var(--tb-mono); }
.was { fill: #ffffff; stroke: #1a1a1a; stroke-width: 2; stroke-dasharray: 8 6; transition: opacity var(--mo-fade) var(--mo-ease); }
.bar { fill: #adf0c7; stroke: #1a1a1a; stroke-width: 2; transition: width var(--mo-move) var(--mo-ease), fill var(--mo-fade) var(--mo-ease); }
.bar.slow { fill: #6eea9e; }
.end { stroke: #333333; stroke-width: 2; stroke-dasharray: 6 6; }
.mv { transition: transform var(--mo-move) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease) 0.4s; }
</style>
