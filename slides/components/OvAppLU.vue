<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: NPB LU, illustration only.
// Source: NPB 2 report, NAS-95-020 §2.3.3: 2-D partitioning into vertical pencils; the SSOR
// sweep proceeds on diagonals from one corner of a plane to the opposite corner; boundary data is
// sent after each diagonal ("wavefront"), "a relatively large number of small communications of
// 5 words each" (40-byte messages).
// Step 0: pencils. Step 1: lower sweep from the top-left corner. Step 2: upper sweep back.
// Step 3: the messages are many and small.
const clk = useClicks('OvAppLU')
const s = computed(() => clk.value)

const T = 104, G = 14, X0 = 400, Y0 = 40
const tx = (c) => X0 + c * (T + G)
const ty = (r) => Y0 + r * (T + G)
// The 16-rank grid shares a view-transition-name with the point grid on the previous slide (OvCalcLU),
// so the page change morphs one into the other; numbers and messages ride along. Named only in the
// main slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-lu-grid; view-transition-class: ov-shared' : ''))
const GW = 4 * T + 3 * G
const tiles = []
for (let r = 0; r < 4; r++) for (let c = 0; c < 4; c++) tiles.push({ r, c, d: r + c })
const D = 240 // ms per diagonal
const tileStyle = (t) => {
  if (s.value === 1) return { transitionDelay: `${t.d * D}ms` }
  if (s.value === 2) return { transitionDelay: `${(6 - t.d) * D}ms` }
  return {}
}
const tileCls = computed(() => (s.value === 1 ? 'lo' : s.value === 2 ? 'up' : s.value >= 3 ? 'up' : ''))
// small messages: from each tile to its right and lower neighbour (lower sweep), reversed for the upper sweep
const msgs = []
for (const t of tiles) {
  if (t.c < 3) msgs.push({ t, x1: tx(t.c) + T, y1: ty(t.r) + T / 2, x2: tx(t.c + 1), y2: ty(t.r) + T / 2 })
  if (t.r < 3) msgs.push({ t, x1: tx(t.c) + T / 2, y1: ty(t.r) + T, x2: tx(t.c) + T / 2, y2: ty(t.r + 1) })
}
const msgStyle = (m) => {
  if (s.value === 1) return { opacity: 1, transitionDelay: `${(m.t.d + 0.5) * D}ms` }
  if (s.value === 2) return { opacity: 1, transitionDelay: `${(6 - m.t.d - 0.5) * D}ms` }
  if (s.value >= 3) return { opacity: 1 }
  return { opacity: 0 }
}
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 560" width="1264" height="550">
    <text x="0" y="60" class="lab">16 ranks,</text>
    <text x="0" y="92" class="lab">one pencil each</text>
    <foreignObject :x="X0" :y="Y0" :width="GW" :height="GW" class="vt-fo">
      <div class="vt-box" :style="vt">
        <svg :viewBox="`${X0} ${Y0} ${GW} ${GW}`" :width="GW" :height="GW" class="vt-svg">
          <rect v-for="(t, i) in tiles" :key="i" :x="tx(t.c)" :y="ty(t.r)" :width="T" :height="T" class="tile" :class="tileCls" :style="tileStyle(t)" />
          <text v-for="(t, i) in tiles" :key="'n' + i" :x="tx(t.c) + T / 2" :y="ty(t.r) + T / 2 + 9" text-anchor="middle" class="num">{{ t.d }}</text>
          <line v-for="(m, i) in msgs" :key="'m' + i" :x1="m.x1" :y1="m.y1" :x2="m.x2" :y2="m.y2" class="msg" :style="msgStyle(m)" />
        </svg>
      </div>
    </foreignObject>
    <text x="1254" y="60" text-anchor="end" class="cap">number = diagonal</text>
    <text x="1254" y="92" text-anchor="end" class="cap">(order of the sweep)</text>
    <text x="1254" y="420" text-anchor="end" class="cap fade" :style="{ opacity: s >= 3 ? 1 : 0 }">each message:</text>
    <text x="1254" y="452" text-anchor="end" class="em fade" :style="{ opacity: s >= 3 ? 1 : 0 }">5 words, 40 bytes</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.num { font-size: 26px; fill: var(--tb-ink); pointer-events: none; }
.tile { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 1.5; transition: fill var(--mo-fade) var(--mo-ease); }
.tile.lo { fill: #adf0c7; }
.tile.up { fill: #6eea9e; }
.msg { stroke: var(--tb-teal); stroke-width: 6; transition: opacity var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
