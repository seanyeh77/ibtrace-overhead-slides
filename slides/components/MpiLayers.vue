<script setup>
import { useClicks } from '../utils/clicks.js'

// The software layers between an MPI program and the network card, and which of them
// ibtrace records. Source: src/libibtrace/exports.map and include/ibtrace/ring.h
// (seanyeh77/ibtrace, commit 4a0f4c1); layer numbers are the ring.h ones.
// Step 0: before: ucp_*, uct_*, ibv_* are recorded; MPI calls are not.
// Step 1: the MPI layer (6) is recorded too, written to its own file.
const clk = useClicks('MpiLayers')
const N = 1
const c = () => Math.min(clk.value, N)

const X = 0, W = 980, H = 84, P = 100      // stack column, row height, row pitch
const LX = 1060                             // label column
const rows = [
  { t: 'MPI program', s: 'compute, then MPI calls', f: '#e7e7e7' },
  { t: 'Open MPI 4.1.6', s: 'MPI_*  PMPI_*  mpi_*_', f: '#adf0c7', mpi: true },
  { t: 'UCX UCP', s: 'ucp_*', f: '#adf0c7', old: 'UCP' },
  { t: 'UCX UCT', s: 'uct_*', f: '#adf0c7', old: 'UCT' },
  { t: 'Verbs', s: 'ibv_*', f: '#adf0c7', old: 'verbs' },
  { t: 'Network card', s: 'mlx5', f: '#6eea9e' },
]
const y = (i) => i * P
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1780 600" width="1780" height="600">
    <defs>
      <marker id="mpilayers-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0,0 L10,5 L0,10 z" fill="#333333" />
      </marker>
    </defs>
    <g v-for="(r, i) in rows" :key="i">
      <rect :x="X" :y="y(i)" :width="W" :height="H" :fill="r.f"
        :stroke="r.mpi && c() === 1 ? 'var(--accent)' : '#1a1a1a'" :stroke-width="r.mpi && c() === 1 ? 4 : 2" />
      <text :x="X + 32" :y="y(i) + 53" class="zt">{{ r.t }}</text>
      <text :x="X + W - 32" :y="y(i) + 53" text-anchor="end" class="t">{{ r.s }}</text>
      <line v-if="i > 0" :x1="X + W / 2" :y1="y(i) - P + H + 2" :x2="X + W / 2" :y2="y(i) - 4"
        stroke="#333333" stroke-width="2" marker-end="url(#mpilayers-arrow)" />
      <text v-if="r.old" :x="LX" :y="y(i) + 53" class="zt">recorded, layer {{ r.old }}</text>
      <text v-if="r.mpi" :x="LX" :y="y(i) + 53" class="zt step" :style="{ opacity: c() === 1 ? 1 : 0 }">recorded, layer MPI</text>
      <text v-if="r.mpi" :x="LX" :y="y(i) + 53" class="zt step m" :style="{ opacity: c() === 0 ? 1 : 0 }">not recorded</text>
    </g>
    <text x="1760" y="580" text-anchor="end" class="zs step-label">Step {{ c() + 1 }} of {{ N + 1 }}  {{ c() ? 'With the MPI layer' : 'Before' }}</text>
  </svg>
</template>

<style scoped>
.step-label { fill: var(--tb-mut); }
</style>
