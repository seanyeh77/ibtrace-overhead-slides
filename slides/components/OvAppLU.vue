<script setup>
import { computed, ref, watch } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: NPB LU on one slide, computation and communication, illustration only.
// Source: NPB 2 report, NAS-95-020. §1: SSOR solves the block lower and block upper triangular systems.
// §2.3.3: 2-D partitioning into vertical pencils; the sweep proceeds on diagonals from one corner of a plane
// to the opposite one; boundary data is sent after each diagonal, "a relatively large number of small
// communications of 5 words each" (40-byte messages).
// Drawn: one plane, 4 x 4 ranks, 2 x 2 points each. A rank starts when the ranks before it are done, so the
// order of a point = 3 per rank diagonal + its diagonal inside the rank.
// Step 0: points and ranks. 1: one point and the neighbours it uses, two of them in other ranks.
// 2: first sweep. 3: second sweep, from the opposite corner. 4: the messages are many and small.
const clk = useClicks('OvAppLU')
const s = computed(() => clk.value)
const fwd = ref(true)   // points take their turn only going forward; going back they change at once
watch(s, (n, o) => { fwd.value = n > o }, { flush: 'sync' })

const R = 4, T = 120, G = 32, STEP = T + G, W = R * T + (R - 1) * G
const LAST = 6 * 3 + 2, MS = 110, LX = 680
const tiles = [], pts = [], arrows = []
for (let r = 0; r < R; r++) for (let c = 0; c < R; c++) {
  const x = c * STEP, y = r * STEP, t0 = (r + c) * 3
  tiles.push({ x, y })
  for (let i = 0; i < 2; i++) for (let j = 0; j < 2; j++) {
    pts.push({ row: 2 * r + i, col: 2 * c + j, x: x + 32 + j * 56, y: y + 32 + i * 56, t: t0 + i + j })
  }
  const mx = x + T / 2, my = y + T / 2, done = t0 + 2.5
  if (c < R - 1) arrows.push({ on: `M${x + T + 3} ${my}h${G - 7}`, back: `M${x + STEP - 3} ${my}h${7 - G}`, t: done })
  if (r < R - 1) arrows.push({ on: `M${mx} ${y + T + 3}v${G - 7}`, back: `M${mx} ${y + STEP - 3}v${7 - G}`, t: done })
}
const ME = { row: 2, col: 4 }   // top-left point of its rank: the left and the upper neighbour are in other ranks
const kind = (p) => {
  if (s.value >= 3) return 'up'
  if (s.value === 2) return 'lo'
  if (s.value === 1) {
    const dr = p.row - ME.row, dc = p.col - ME.col
    if (dr === 0 && dc === 0) return 'me'
    if (dr + dc === -1 && dr * dc === 0) return 'lo'
    if (dr + dc === 1 && dr * dc === 0) return 'old'
  }
  return ''
}
const wait = (t) => {
  if (!fwd.value) return '0ms'
  return `${s.value === 2 ? t * MS : s.value === 3 ? (LAST - t) * MS : 0}ms`
}
const order = (p) => (s.value >= 3 ? LAST - p.t : p.t) + 1
const key = [['me', 'point being updated'], ['lo', 'new value, this sweep'], ['old', 'old value']]
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 -2 1266 584" width="1266" height="584">
    <defs>
      <marker id="ovlu-arw" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="3.2" markerHeight="3.2" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="var(--tb-teal)" />
      </marker>
    </defs>
    <rect v-for="(t, i) in tiles" :key="'t' + i" :x="t.x" :y="t.y" :width="T" :height="T" class="tile" />
    <path v-for="(a, i) in arrows" :key="'a' + i" :d="a.on" class="msg" marker-end="url(#ovlu-arw)" :style="{ opacity: s === 2 ? 1 : 0, transitionDelay: s === 2 ? wait(a.t) : '0ms' }" />
    <path v-for="(a, i) in arrows" :key="'b' + i" :d="a.back" class="msg" marker-end="url(#ovlu-arw)" :style="{ opacity: s >= 3 ? 1 : 0, transitionDelay: s === 3 ? wait(a.t - 2) : '0ms' }" />
    <circle v-for="(p, i) in pts" :key="'p' + i" :cx="p.x" :cy="p.y" r="22" class="pt" :class="kind(p)" :style="{ transitionDelay: wait(p.t) }" />
    <text v-for="(p, i) in pts" :key="'n' + i" :x="p.x" :y="p.y + 8" text-anchor="middle" class="num" :style="{ opacity: s >= 2 ? 1 : 0, transitionDelay: s === 2 ? wait(p.t) : '0ms' }">{{ order(p) }}</text>

    <rect :x="LX - 14" y="8" width="28" height="28" class="tile" />
    <text :x="LX + 32" y="30" class="lab">one rank, 4 points of this plane</text>
    <g class="fade" :style="{ opacity: s === 1 ? 1 : 0 }">
      <template v-for="(k, i) in key" :key="k[0]">
        <circle :cx="LX" :cy="76 + i * 54" r="14" class="pt" :class="k[0]" />
        <text :x="LX + 32" :y="84 + i * 54" class="lab">{{ k[1] }}</text>
      </template>
    </g>
    <g class="fade" :style="{ opacity: s >= 2 ? 1 : 0 }">
      <circle :cx="LX" cy="76" r="14" class="pt" :class="s >= 3 ? 'up' : 'lo'" />
      <text :x="LX + 32" y="84" class="lab">number = order of the update</text>
      <path :d="`M${LX - 14} 130h25`" class="msg" marker-end="url(#ovlu-arw)" />
      <text :x="LX + 32" y="138" class="lab">rank done, send its edge to the next</text>
    </g>
    <g class="fade" :style="{ opacity: s >= 4 ? 1 : 0 }">
      <text :x="LX - 14" y="530" class="cap">each message:</text>
      <text :x="LX - 14" y="568" class="em">one edge, 5 words per point</text>
    </g>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.num { font-size: 24px; fill: var(--tb-ink); transition: opacity var(--mo-fade) var(--mo-ease); }
.tile { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; }
.pt { fill: #ffffff; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.pt.me { fill: var(--tb-teal); }
.pt.lo { fill: #adf0c7; }
.pt.up { fill: #6eea9e; }
.pt.old { fill: #aeacac; }
.msg { fill: none; stroke: var(--tb-teal); stroke-width: 5; transition: opacity var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
