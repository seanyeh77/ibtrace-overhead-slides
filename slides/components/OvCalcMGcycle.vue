<script setup>
import { computed } from 'vue'
import { useSlideContext } from '@slidev/client'
import { useClicks } from '../utils/clicks.js'
import { tex } from '../utils/tex.js'

// Not on a slide now (OvCalcMG is); kept because NOTES-overview.md quotes its numbers.
// What MG computes. One two-grid cycle on a 2-D model problem, computed here.
// A square plate, left edge held at 100, other edges at 0; each inner point = average of its four
// neighbours. Start: all inner points 0.
// Step 1: K1 Jacobi sweeps on the fine grid. The error left over (answer - current) is smooth.
// Step 2: the residual is moved to the coarse grid (every 4th point, full weighting) and the coarse
//   grid solves for the error (Jacobi sweeps until within 0.5 of its exact solution).
// Step 3: the coarse error is interpolated (bilinear), added to the fine grid, then K3 more sweeps.
// Shown: temperature maps, the numbers of the middle row, and the middle row's error as bars.
const clk = useClicks('OvCalcMGcycle')
const s = computed(() => clk.value)
const n = 25, m = 7, R = 4, MID = 12, K1 = 8, K3 = 8
const onEdge = (i, j, sz) => i === 0 || j === 0 || i === sz - 1 || j === sz - 1
const init = () => Array.from({ length: n }, () => Array.from({ length: n }, (_, j) => (j === 0 ? 100 : 0)))
const zeros = (sz) => Array.from({ length: sz }, () => Array(sz).fill(0))
const sweep = (a, sz, f) => {
  const b = a.map((r) => r.slice())
  for (let i = 1; i < sz - 1; i++) for (let j = 1; j < sz - 1; j++) {
    b[i][j] = (a[i - 1][j] + a[i + 1][j] + a[i][j - 1] + a[i][j + 1] + (f ? f[i][j] : 0)) / 4
  }
  return b
}
const run = (u, k) => { for (let t = 0; t < k; t++) u = sweep(u, n); return u }
const gap = (u, ex) => Math.max(...u.flatMap((r, i) => r.map((v, j) => Math.abs(v - ex[i][j]))))
const answer = run(init(), 4000)
let need = 0
for (let a = init(); gap(a, answer) >= 1; a = sweep(a, n)) need++
const cycle = (u0) => {
  const pre = run(u0, K1)
  const res = pre.map((r, i) => r.map((x, j) => (onEdge(i, j, n) ? 0 : pre[i - 1][j] + pre[i + 1][j] + pre[i][j - 1] + pre[i][j + 1] - 4 * x)))
  const rc = zeros(m).map((r, I) => r.map((_, J) => {
    if (onEdge(I, J, m)) return 0
    let sum = 0, w = 0
    for (let di = 1 - R; di < R; di++) for (let dj = 1 - R; dj < R; dj++) {
      const ww = (R - Math.abs(di)) * (R - Math.abs(dj))
      sum += ww * res[I * R + di][J * R + dj]; w += ww
    }
    return (sum / w) * R * R
  }))
  const exact = (() => { let e = zeros(m); for (let t = 0; t < 3000; t++) e = sweep(e, m, rc); return e })()
  let E = zeros(m), kc = 0
  while (gap(E, exact) >= 0.5) { E = sweep(E, m, rc); kc++ }
  const corr = pre.map((r, i) => r.map((x, j) => {
    if (onEdge(i, j, n)) return x
    const I = Math.min(Math.floor(i / R), m - 2), J = Math.min(Math.floor(j / R), m - 2)
    const fi = i / R - I, fj = j / R - J
    return x + (1 - fi) * (1 - fj) * E[I][J] + fi * (1 - fj) * E[I + 1][J] + (1 - fi) * fj * E[I][J + 1] + fi * fj * E[I + 1][J + 1]
  }))
  return { pre, E, kc, post: run(corr, K3) }
}
const c1 = cycle(init())
let cycles = 1, coarseTotal = c1.kc
for (let u = c1.post; gap(u, answer) >= 1 && cycles < 50; cycles++) { const c = cycle(u); u = c.post; coarseTotal += c.kc }
const cur = computed(() => (s.value >= 3 ? c1.post : s.value >= 1 ? c1.pre : init()))
const err = computed(() => answer[MID].map((v, j) => v - cur.value[MID][j]))
const maxErr = computed(() => Math.round(gap(cur.value, answer)))
const Emax = Math.max(...c1.E.flat())
const shade = (v, top = 100) => ({ fillOpacity: 0.04 + 0.96 * Math.max(0, v / top) })
const ink = (v) => (v > 55 ? 'light' : '')
const C = 11, P = n * C, Y = 52, FX = 400, CX = 800, CC = P / m
const SW = 44, SG = 4, sx = (j) => j * (SW + SG)
const BASE = 612
const ERR_TEX = tex('$\\text{error} = \\text{answer} - \\text{fine grid}$, middle row')
// The fine grid shares a view-transition-name with the 16-rank grid on the next slide (OvAppMG), so the
// page change morphs one into the other. An SVG child cannot be captured, so the grid sits in a
// foreignObject with its own <svg>. Named only in the main slide view, never in previews.
const { $renderContext } = useSlideContext()
const vt = computed(() => ($renderContext?.value === 'slide' ? 'view-transition-name: ov-mg-grid; view-transition-class: ov-shared' : ''))
const capt = [
  'a plate, left edge held at 100: find the temperature inside',
  `${K1} sweeps on the fine grid: the error left over is smooth and shrinks slowly`,
  `the coarse grid, ${m} x ${m} points, works out that error in ${c1.kc} sweeps`,
  `add the coarse result to the fine grid, then ${K3} more sweeps`,
]
</script>

<template>
  <svg class="dg ovapp" viewBox="-10 -10 1274 740" width="1264" height="730">
    <text x="0" y="24" class="hd">{{ capt[Math.min(s, 3)] }}</text>

    <text x="0" :y="Y + P + 32" class="lab">answer</text>
    <template v-for="(r, i) in answer" :key="'a' + i">
      <rect v-for="(v, j) in r" :key="j" :x="j * C" :y="Y + i * C" :width="C" :height="C" class="px" :style="shade(v)" />
    </template>
    <rect x="0" :y="Y" :width="P" :height="P" class="frame" />
    <rect x="0" :y="Y + MID * C" :width="P" :height="C" class="row" />

    <text :x="FX" :y="Y + P + 32" class="lab">fine grid, {{ n }} x {{ n }}</text>
    <foreignObject :x="FX" :y="Y" :width="P" :height="P" class="vt-fo">
      <div class="vt-box" :style="vt">
        <svg :viewBox="`${FX} ${Y} ${P} ${P}`" :width="P" :height="P" class="vt-svg">
          <template v-for="(r, i) in cur" :key="'f' + i">
            <rect v-for="(v, j) in r" :key="j" :x="FX + j * C" :y="Y + i * C" :width="C" :height="C" class="px" :style="shade(v)" />
          </template>
          <rect :x="FX" :y="Y" :width="P" :height="P" class="frame" />
          <rect :x="FX" :y="Y + MID * C" :width="P" :height="C" class="row" />
        </svg>
      </div>
    </foreignObject>

    <g class="fade" :style="{ opacity: s === 2 ? 1 : 0 }">
      <text :x="CX" :y="Y + P + 32" class="lab">coarse grid: the error</text>
      <template v-for="(r, i) in c1.E" :key="'c' + i">
        <rect v-for="(v, j) in r" :key="j" :x="CX + j * CC" :y="Y + i * CC" :width="CC" :height="CC" class="px cg" :style="shade(v, Emax)" />
      </template>
      <rect :x="CX" :y="Y" :width="P" :height="P" class="frame" />
      <rect :x="CX" :y="Y + (MID / R) * CC" :width="P" :height="CC" class="row" />
    </g>

    <text x="0" y="410" class="lab">fine grid, middle row</text>
    <g v-for="(v, j) in cur[MID]" :key="'n' + j">
      <rect :x="sx(j)" y="422" :width="SW" height="44" class="cell" :style="shade(v)" />
      <text :x="sx(j) + SW / 2" y="452" text-anchor="middle" class="num" :class="ink(v)">{{ Math.round(v) }}</text>
    </g>

    <foreignObject x="0" y="480" width="900" height="34">
      <div class="fo"><span v-html="ERR_TEX" /></div>
    </foreignObject>
    <text :x="sx(n - 1) + SW" y="504" text-anchor="end" class="cap">largest error on the plate: {{ maxErr }}</text>
    <line x1="0" :y1="BASE" :x2="sx(n - 1) + SW" :y2="BASE" class="axis" />
    <rect v-for="(e, j) in err" :key="'e' + j" :x="sx(j) + 6" :y="BASE - Math.max(0, e)" :width="SW - 12"
      :height="Math.abs(e)" class="bar" />
    <g class="fade" :style="{ opacity: s === 2 ? 1 : 0 }">
      <template v-for="(v, J) in c1.E[MID / R]" :key="'m' + J">
        <line :x1="sx(J * R) - 4" :y1="BASE - v" :x2="sx(J * R) + SW + 4" :y2="BASE - v" class="mark" />
        <text v-if="J > 0 && J < m - 1" :x="sx(J * R) + SW / 2" :y="BASE + 30" text-anchor="middle" class="mnum">{{ Math.round(v) }}</text>
      </template>
    </g>

    <text x="0" y="680" class="cap fade" :style="{ opacity: s >= 1 ? 1 : 0 }">sweeps on the fine grid alone: {{ need }} to get within 1 everywhere</text>
    <text x="0" y="716" class="em fade" :style="{ opacity: s >= 3 ? 1 : 0 }">repeat this cycle: {{ cycles }} cycles = {{ cycles * (K1 + K3) }} fine sweeps + {{ coarseTotal }} coarse sweeps</text>
  </svg>
</template>

<style scoped>
.ovapp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.hd { font-size: 26px; font-weight: 600; fill: var(--tb-ink); }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.em { font-size: 26px; font-weight: 600; fill: var(--tb-teal); }
.num { font-size: 24px; fill: var(--tb-ink); font-variant-numeric: tabular-nums; }
.num.light { fill: #ffffff; }
.mnum { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.px { fill: var(--tb-teal); stroke: none; transition: fill-opacity var(--mo-fade) var(--mo-ease); }
.px.cg { stroke: #ffffff; stroke-width: 1; }
.cell { fill: var(--tb-teal); stroke: #1a1a1a; stroke-width: 1.5; transition: fill-opacity var(--mo-fade) var(--mo-ease); }
.bar { fill: #aeacac; transition: y var(--mo-move) var(--mo-ease), height var(--mo-move) var(--mo-ease); }
.mark { stroke: #1a1a1a; stroke-width: 4; }
.axis { stroke: #1a1a1a; stroke-width: 1.5; }
.frame { fill: none; stroke: #1a1a1a; stroke-width: 1.5; }
.row { fill: none; stroke: #1a1a1a; stroke-width: 2.5; stroke-dasharray: 6 4; }
.fo { height: 100%; display: flex; align-items: center; font-size: 24px; font-weight: 600; color: var(--tb-ink); white-space: nowrap; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
.vt-fo, .vt-svg { overflow: visible; }
.vt-box { width: 100%; height: 100%; }
.vt-svg { display: block; }
</style>
