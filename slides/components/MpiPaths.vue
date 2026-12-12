<script setup>
import { useClicks } from '../utils/clicks.js'

// How a C and a Fortran MPI call reach Open MPI 4.1.6, and where ibtrace sits.
// Source: src/libibtrace/hooks/mpi.c header comment (seanyeh77/ibtrace, commit 4a0f4c1),
// docs/plan/MPI_HOOK_DESIGN.md section 1.
// Step 0: C. MPI_Send is a weak alias of PMPI_Send; the preloaded library defines
//         MPI_Send first, records, and calls PMPI_Send.
// Step 1: Fortran without a Fortran wrapper: mpi_send_ in libmpi_mpifh calls
//         PMPI_Send directly, so MPI_Send never runs and nothing is recorded.
// Step 2: ibtrace also defines mpi_send_; it records and calls the real one, whose
//         PMPI_Send call does not pass through ibtrace again: one record per call.
const clk = useClicks('MpiPaths')
const N = 2
const c = () => Math.min(clk.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
const hot = (k) => (c() === k ? 'var(--accent)' : '#1a1a1a')
const hw = (k) => (c() === k ? 4 : 2)

const W = 380, GAP = 80, H = 150
const X = [0, 1, 2, 3].map((i) => i * (W + GAP))
const mid = (i) => X[i] + W / 2
const YC = 70, YF = 390           // the two rows
const cy = (y) => y + H / 2

const rows = [
  { y: YC, label: 'C', boxes: [
    { i: 0, t: 'C program', s: 'MPI_Send(...)', f: '#e7e7e7', k: 0 },
    { i: 1, t: 'libibtrace.so', s: 'MPI_Send', f: '#adf0c7', k: 0, hot: 0 },
    { i: 3, t: 'libmpi.so', s: 'PMPI_Send', f: '#6eea9e', k: 0 },
  ] },
  { y: YF, label: 'Fortran', boxes: [
    { i: 0, t: 'Fortran program', s: 'call mpi_send(...)', f: '#e7e7e7', k: 1 },
    { i: 2, t: 'libmpi_mpifh.so', s: 'mpi_send_', f: '#6eea9e', k: 1 },
    { i: 3, t: 'libmpi.so', s: 'PMPI_Send', f: '#6eea9e', k: 1, hot: 1 },
  ] },
]
const steps = ['C', 'Fortran, C wrapper only', 'Fortran wrapper']
</script>

<template>
  <svg class="dg" viewBox="-10 -10 1780 640" width="1780" height="640">
    <defs>
      <marker id="mpipaths-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0,0 L10,5 L0,10 z" fill="#333333" />
      </marker>
    </defs>
    <g v-for="(r, ri) in rows" :key="ri">
      <text :x="0" :y="r.y - 22" class="zt">{{ r.label }}</text>
      <g v-for="b in r.boxes" :key="b.i" class="step" :style="on(b.k)">
        <rect :x="X[b.i]" :y="r.y" :width="W" :height="H" :fill="b.f"
          :stroke="b.hot !== undefined ? hot(b.hot) : '#1a1a1a'" :stroke-width="b.hot !== undefined ? hw(b.hot) : 2" />
        <text :x="mid(b.i)" :y="r.y + 60" text-anchor="middle" class="zt">{{ b.t }}</text>
        <text :x="mid(b.i)" :y="r.y + 106" text-anchor="middle" class="t">{{ b.s }}</text>
      </g>
    </g>
    <!-- C row: program -> ibtrace -> libmpi -->
    <line :x1="X[0] + W + 2" :y1="cy(YC)" :x2="X[1] - 4" :y2="cy(YC)" stroke="#333333" stroke-width="2" marker-end="url(#mpipaths-arrow)" />
    <line :x1="X[1] + W + 2" :y1="cy(YC)" :x2="X[3] - 4" :y2="cy(YC)" stroke="#333333" stroke-width="2" marker-end="url(#mpipaths-arrow)" />
    <!-- Fortran row, step 1: program straight to libmpi_mpifh -->
    <line class="step" :style="{ opacity: c() === 1 ? 1 : 0 }" :x1="X[0] + W + 2" :y1="cy(YF)" :x2="X[2] - 4" :y2="cy(YF)"
      stroke="#333333" stroke-width="2" marker-end="url(#mpipaths-arrow)" />
    <line class="step" :style="on(1)" :x1="X[2] + W + 2" :y1="cy(YF)" :x2="X[3] - 4" :y2="cy(YF)"
      stroke="#333333" stroke-width="2" marker-end="url(#mpipaths-arrow)" />
    <!-- Fortran row, step 2: the Fortran wrapper in between -->
    <g class="step" :style="on(2)">
      <rect :x="X[1]" :y="YF" :width="W" :height="H" fill="#adf0c7" :stroke="hot(2)" :stroke-width="hw(2)" />
      <text :x="mid(1)" :y="YF + 60" text-anchor="middle" class="zt">libibtrace.so</text>
      <text :x="mid(1)" :y="YF + 106" text-anchor="middle" class="t">mpi_send_</text>
      <line :x1="X[0] + W + 2" :y1="cy(YF)" :x2="X[1] - 4" :y2="cy(YF)" stroke="#333333" stroke-width="2" marker-end="url(#mpipaths-arrow)" />
      <line :x1="X[1] + W + 2" :y1="cy(YF)" :x2="X[2] - 4" :y2="cy(YF)" stroke="#333333" stroke-width="2" marker-end="url(#mpipaths-arrow)" />
    </g>
    <text x="1760" y="620" text-anchor="end" class="zs step-label">Step {{ c() + 1 }} of {{ N + 1 }}  {{ steps[c()] }}</text>
  </svg>
</template>

<style scoped>
.step-label { fill: var(--tb-mut); }
</style>
