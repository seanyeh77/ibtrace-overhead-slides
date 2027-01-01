<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview, programs chapter: NPB MG on one slide, computation and communication, illustration only (no measured values).
// Computation: every operation in mg3P() of NPB 3.4.3 mg.f90 (rprj3, psinv, resid, interp) reads the points around a
// point; one V-cycle goes from the finest grid down to the coarsest and back up.
// Communication, from setup() in NPB3.4-MPI/MG/mg.f90, one axis with P ranks and N points: rank i owns
// floor((i+1)N/P) - floor(iN/P) points; a rank without points is skipped and the partner step doubles.
// Drawn: one 2-D slice, 4 x 4 ranks, 8 / 4 / 2 points per axis. The wrap-around partners (the grid is periodic) are left out.
// Step 0: fine grid, one point and the points it reads, some of them in other ranks. 1: so the ranks exchange.
// 2: 4 x 4 points. 3: 2 x 2 points. 4: back up to the fine grid.
// Words at the arrows, from mg3P(): down is rprj3 (weighted average of the residual) only; the coarsest grid is psinv
// (smooth); up is interp (add the coarse correction), resid, psinv. rprj3, resid and psinv end in comm3 (exchange).
const clk = useClicks('OvAppMG')
const s = computed(() => clk.value)

const P = 4, T = 44, G = 18, STEP = T + G, W = P * T + (P - 1) * G
const PITCH = 258, OUT = 11, LW = 4
const own = (i, n) => Math.floor(((i + 1) * n) / P) - Math.floor((i * n) / P)
const mid = (i) => i * STEP + T / 2

const map = (n) => {
  const tiles = [], dots = [], lines = [], me = n / 2 - 1   // me: the point being computed
  for (let r = 0; r < P; r++) for (let c = 0; c < P; c++) {
    const a = own(c, n), b = own(r, n), on = a > 0 && b > 0
    tiles.push({ x: c * STEP, y: r * STEP, on })
    if (!on) continue
    const i0 = Math.floor((r * n) / P), j0 = Math.floor((c * n) / P)
    for (let i = 0; i < b; i++) for (let j = 0; j < a; j++) {
      const d = Math.max(Math.abs(i0 + i - me), Math.abs(j0 + j - me))
      dots.push({ x: c * STEP + (T * (j + 0.5)) / a, y: r * STEP + (T * (i + 0.5)) / b, kind: d === 0 ? 'me' : d === 1 ? 'near' : '' })
    }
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

const Y = [32, 232, 432]
const stops = [[8, 0, 0], [4, 1, 2], [2, 2, 3], [4, 1, 4], [8, 0, 4]].map(([n, level, at], i) => ({ n, at, x: i * PITCH, y: Y[level], ...map(n) }))
const ops = [
  { at: 2, x: 0, y: 376, t: ['average residual,', 'then exchange'] },
  { at: 3, x: 300, y: 576, t: ['average residual,', 'then exchange'] },
  { at: 3, x: 520, y: 424, t: ['smooth, then exchange'] },
  { at: 4, x: 772, y: 576, t: ['add correction;', 'residual, smooth,', 'exchange after each'] },
  { at: 4, x: 1030, y: 376, t: ['add correction;', 'residual, smooth,', 'exchange after each'] },
]
const arrows = stops.slice(1).map((b, i) => {
  const a = stops[i]
  const d = b.y > a.y
    ? `M${a.x + W / 2} ${a.y + W + 10}V${b.y + W / 2}H${b.x - 16}`
    : `M${a.x + W + 26} ${a.y + W / 2}H${b.x + W / 2}V${b.y + W + 10}`
  return { d, at: b.at }
})
</script>

<template>
  <svg class="dg ovapp" viewBox="-2 0 1266 682" width="1266" height="682">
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
        <div class="vt-box">
          <svg :viewBox="`0 0 ${W} ${W}`" :width="W" :height="W" class="vt-svg">
            <rect v-for="(t, k) in m.tiles" :key="'t' + k" :x="t.x" :y="t.y" :width="T" :height="T" class="tile" :class="{ on: t.on }" />
            <path v-for="(d, k) in m.lines" :key="'l' + k" :d="d" class="xch fade" :stroke-width="LW" :style="{ opacity: s >= 1 ? 1 : 0 }" />
            <circle v-for="(d, k) in m.dots" :key="'d' + k" :cx="d.x" :cy="d.y" r="8" class="pt" :class="d.kind" />
          </svg>
        </div>
      </foreignObject>
    </template>
    <g v-for="(o, i) in ops" :key="'o' + i" class="fade" :style="{ opacity: s >= o.at ? 1 : 0 }">
      <text v-for="(t, j) in o.t" :key="j" :x="o.x" :y="o.y + j * 28 - (i === 2 ? 46 : 0)" class="op">{{ t }}</text>
    </g>
    <circle cx="12" cy="494" r="8" class="pt me" />
    <text x="36" y="502" class="lab">point being computed</text>
    <circle cx="12" cy="534" r="8" class="pt near" />
    <text x="36" y="542" class="lab">points it reads</text>
    <rect x="1" y="563" width="22" height="22" class="tile on" />
    <text x="36" y="582" class="lab">one rank</text>
    <g class="fade" :style="{ opacity: s >= 1 ? 1 : 0 }">
      <path d="M1 614h22" class="xch" :stroke-width="LW" />
      <text x="36" y="622" class="lab">ranks exchange edges</text>
    </g>
    <g class="fade" :style="{ opacity: s >= 3 ? 1 : 0 }">
      <rect x="1" y="643" width="22" height="22" class="tile" />
      <text x="36" y="662" class="lab">rank without points</text>
    </g>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; fill: var(--tb-ink); }
.op { font-size: 24px; fill: var(--tb-teal); }
.arrow { fill: none; stroke: #333333; stroke-width: 2; }
.slot { fill: none; stroke: #aeacac; stroke-width: 1.5; stroke-dasharray: 6 6; }
.tile { fill: #ffffff; stroke: #aeacac; stroke-width: 1.5; }
.tile.on { fill: #e7e7e7; stroke: #1a1a1a; }
.xch { fill: none; stroke: var(--tb-teal); }
.pt { fill: #ffffff; stroke: #1a1a1a; stroke-width: 1.5; }
.pt.near { fill: #6eea9e; }
.pt.me { fill: var(--tb-teal); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
