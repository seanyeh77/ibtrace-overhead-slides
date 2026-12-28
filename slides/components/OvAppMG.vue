<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: who NPB MG exchanges with on each grid level, illustration only (no measured values).
// Rule from setup() in NPB3.4.3 NPB3.4-MPI/MG/mg.f90, one axis with P ranks and N points: rank i owns
// floor((i+1)N/P) - floor(iN/P) points; a rank without points is skipped and the partner step doubles.
// Drawn: one 2-D slice, 4 x 4 ranks, 8 / 4 / 2 points per axis. The wrap-around partners (the grid is
// periodic) are left out. Step 0: fine grid. 1: 4 x 4 points. 2: 2 x 2 points. 3: back up to the fine grid.
const clk = useClicks('OvAppMG')
const s = computed(() => clk.value)

const P = 4, T = 44, G = 18, STEP = T + G, W = P * T + (P - 1) * G
const PITCH = 258, OUT = 11, LW = 4
const own = (i, n) => Math.floor(((i + 1) * n) / P) - Math.floor((i * n) / P)
const mid = (i) => i * STEP + T / 2

const map = (n) => {
  const tiles = [], dots = [], lines = []
  for (let r = 0; r < P; r++) for (let c = 0; c < P; c++) {
    const a = own(c, n), b = own(r, n), on = a > 0 && b > 0
    tiles.push({ x: c * STEP, y: r * STEP, on })
    if (!on) continue
    for (let i = 0; i < b; i++) for (let j = 0; j < a; j++) dots.push([c * STEP + (T * (j + 0.5)) / a, r * STEP + (T * (i + 0.5)) / b])
  }
  if (n >= P) {
    for (let k = 0; k < P; k++) for (let i = 0; i < P - 1; i++) {
      lines.push(`M${i * STEP + T} ${mid(k)}h${G}`, `M${mid(k)} ${i * STEP + T}v${G}`)
    }
  } else {
    // The two ranks with points on an axis; lines run in the gaps, around the ranks without points.
    const [p, q] = [...Array(P).keys()].filter((i) => own(i, n) > 0)
    const lo = p * STEP, hi = q * STEP + T
    lines.push(
      `M${mid(p)} ${lo}v${-OUT}H${mid(q)}v${OUT}`, `M${mid(p)} ${hi}v${OUT}H${mid(q)}v${-OUT}`,
      `M${lo} ${mid(p)}h${-OUT}V${mid(q)}h${OUT}`, `M${hi} ${mid(p)}h${OUT}V${mid(q)}h${-OUT}`,
    )
  }
  return { tiles, dots, lines }
}

const Y = [32, 256, 480]
const stops = [[8, 0, 0], [4, 1, 1], [2, 2, 2], [4, 1, 3], [8, 0, 3]].map(([n, level, at], i) => ({ n, at, x: i * PITCH, y: Y[level], ...map(n) }))
const arrows = stops.slice(1).map((b, i) => {
  const a = stops[i]
  const d = b.y > a.y
    ? `M${a.x + W / 2} ${a.y + W + 10}V${b.y + W / 2}H${b.x - 16}`
    : `M${a.x + W + 26} ${a.y + W / 2}H${b.x + W / 2}V${b.y + W + 10}`
  return { d, at: b.at }
})

// Why the cycle goes down and up again: standard multigrid reasoning, computed on the previous slide (OvCalcMGcycle).
const why = [
  { at: 1, x: 0, head: '為什麼縮小', text: '每算一輪，修正只傳到相鄰的格點。格點變少，大範圍的誤差幾輪就能修正。' },
  { at: 3, x: 922, head: '為什麼放大', text: '答案要在細網格上。把修正量加回去，再算幾輪，消掉剩下的小誤差。' },
]

// The first map shares a view-transition-name with the fine grid on the previous slide (OvCalcMGcycle),
// so the page change morphs one into the other. Named only in the main slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-mg-grid; view-transition-class: ov-shared' : ''))
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 0 1266 730" width="1266" height="730">
    <defs>
      <marker id="ov-mg-arrow" markerWidth="12" markerHeight="12" refX="9" refY="5" orient="auto" markerUnits="userSpaceOnUse">
        <path d="M0 0L10 5L0 10z" fill="#333333" />
      </marker>
    </defs>
    <path v-for="(a, i) in arrows" :key="'a' + i" :d="a.d" class="arrow fade" marker-end="url(#ov-mg-arrow)" :style="{ opacity: s >= a.at ? 1 : 0 }" />
    <template v-for="(m, i) in stops" :key="i">
      <text :x="m.x + W / 2" :y="m.y - 10" text-anchor="middle" class="lab">{{ m.n }} x {{ m.n }} points</text>
      <rect :x="m.x" :y="m.y" :width="W" :height="W" class="slot fade" :style="{ opacity: s >= m.at ? 0 : 1 }" />
      <foreignObject :x="m.x" :y="m.y" :width="W" :height="W" class="vt-fo fade" :style="{ opacity: s >= m.at ? 1 : 0 }">
        <div class="vt-box" :style="i === 0 ? vt : ''">
          <svg :viewBox="`0 0 ${W} ${W}`" :width="W" :height="W" class="vt-svg">
            <rect v-for="(t, k) in m.tiles" :key="'t' + k" :x="t.x" :y="t.y" :width="T" :height="T" class="tile" :class="{ on: t.on }" />
            <path v-for="(d, k) in m.lines" :key="'l' + k" :d="d" class="xch" :stroke-width="LW" />
            <circle v-for="(d, k) in m.dots" :key="'d' + k" :cx="d[0]" :cy="d[1]" r="4" class="pt" />
          </svg>
        </div>
      </foreignObject>
    </template>
    <foreignObject v-for="w in why" :key="w.head" :x="w.x" y="540" width="340" height="190" class="fade" :style="{ opacity: s >= w.at ? 1 : 0 }">
      <div class="why"><b>{{ w.head }}</b><br>{{ w.text }}</div>
    </foreignObject>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.arrow { fill: none; stroke: #333333; stroke-width: 2; }
.slot { fill: none; stroke: #aeacac; stroke-width: 1.5; stroke-dasharray: 6 6; }
.tile { fill: #ffffff; stroke: #aeacac; stroke-width: 1.5; }
.tile.on { fill: #adf0c7; stroke: #1a1a1a; }
.xch { fill: none; stroke: var(--tb-teal); }
.pt { fill: #1a1a1a; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.why { font-size: 28px; line-height: 1.5; color: var(--tb-ink); }
.why b { font-weight: 600; color: var(--tb-teal); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
