<script setup>
import { useClicks } from '../utils/clicks.js'

// Illustration (not measured data): why "computing" and "waiting" cannot be told apart from
// counter totals. One iteration of one MPI rank, time from left to right.
// Step 0: wall time of the iteration, split at the MPI boundary into outside and inside MPI.
// Step 1: lane "CPU executing" covers most of the outside-MPI part.
// Step 2: lane "memory request pending" partly overlaps execution, partly fills its gaps (stalls);
//         one overlap is highlighted: the CPU computes and waits at the same time.
// Step 3: inside MPI the CPU is also executing (the library polls for the message) although the
//         rank waits on the network; highlighted.
// Step 4: hardware counters only give totals: the pieces of each lane slide together into one bar.
//         Lengths never change, so a longer bar always means more time; only the positions are lost.
// Step 5: the pieces go back to their place, are cut where the two lanes overlap, appear below at the
//         same time positions, then slide together by kind: compute only, compute while waiting,
//         waiting only. Same lengths again, so together they equal outside MPI.
const clk = useClicks('OvOverlap')
const N = 5
const c = () => Math.min(clk.value, N)
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
const only = (k) => ({ opacity: c() === k ? 1 : 0 })

// ---- geometry (px in the 1760 wide drawing) ----
const X0 = 320                 // time axis start
const OUT = 780                // width of the outside-MPI part
const IN = 320                 // width of the inside-MPI part
const XB = X0 + OUT            // MPI boundary
const X1 = XB + IN             // end of the iteration
const WALL_Y = 50, WALL_H = 64 // wall-time bar
const LH = 56                  // lane height
const EXE_Y = 180, MEM_Y = 300 // lane tops
const AX_Y = 420               // time axis
const CELL_Y = 500, CELL_H = 64
const NOTE_Y = 396             // baseline of the step 2 and 3 labels
// ---- segments, as offsets from X0 (illustrative lengths) ----
// CPU executing, outside MPI; the gaps are where the CPU is stalled.
const EXE = [[0, 180], [230, 410], [470, 630], [680, 780]]
// CPU executing inside MPI: the library polls for the message.
const SPIN = [790, 1090]
// memory request pending, outside MPI: overlaps EXE and covers every gap of EXE.
const MEM = [[100, 230], [330, 470], [560, 680], [720, 780]]
const HL = [330, 410]          // the overlap highlighted in step 2
const TX = 1460                // labels at the right (step 4)

const len = (s) => s[1] - s[0]
const inter = (a, b) => Math.max(0, Math.min(a[1], b[1]) - Math.max(a[0], b[0]))
const both = EXE.reduce((t, e) => t + MEM.reduce((u, m) => u + inter(e, m), 0), 0)
const exeOut = EXE.reduce((t, s) => t + len(s), 0)
const memOut = MEM.reduce((t, s) => t + len(s), 0)
const cells = [
  { w: exeOut - both, t: 'compute only', f: '#6eea9e' },
  { w: both, t: 'compute while waiting', f: 'url(#ovov-stripe)', hl: true },
  { w: memOut - both, t: 'waiting only', f: '#adf0c7' },
]
// sum check: compute only + while waiting + waiting only must equal OUT
if (cells.reduce((t, x) => t + x.w, 0) !== OUT) console.warn('OvOverlap: cells do not sum to outside MPI')
let acc = X0
for (const cl of cells) { cl.x = acc; acc += cl.w }

const exeSegs = [...EXE, SPIN]
const exeTot = exeSegs.reduce((t, s) => t + len(s), 0)
const memTot = memOut
const packed = (segs) => { let a = 0; return segs.map((s) => { const o = a; a += len(s); return o }) }
const exeOff = packed(exeSegs), memOff = packed(MEM)
const MOVE = 'var(--mo-move) var(--mo-ease)', FADE = 'var(--mo-fade) var(--mo-ease)'
// one plain bar over the packed pieces once they have arrived, so no piece boundary is left
const totStyle = () => ({ opacity: c() === 4 ? 1 : 0, transition: c() === 4 ? `opacity ${FADE} 1.2s` : 'opacity 0.1s' })
const segStyle = (s, i, off, y, vis) => {
  const col = c() === 4
  return {
    x: X0 + (col ? off[i] : s[0]) + 'px',
    y: y + 'px',
    width: len(s) + 'px',
    height: LH + 'px',
    opacity: vis ? 1 : 0,
    transition: `x ${MOVE} ${i * 90}ms, opacity ${FADE}`,
  }
}
// step 5: outside MPI cut wherever either lane starts or stops; each piece belongs to one kind
const at = (segs, x) => segs.some((s) => s[0] <= x && x < s[1])
const cuts = [...new Set([0, OUT, ...EXE.flat(), ...MEM.flat()])].sort((a, b) => a - b)
const fill = cells.map((cl) => cl.x)
const pieces = cuts.slice(1).map((b, i) => {
  const a = cuts[i], k = at(EXE, a) ? (at(MEM, a) ? 1 : 0) : 2
  const to = fill[k]
  fill[k] += b - a
  return { from: X0 + a, to, w: b - a, f: cells[k].f }
})
const pieceStyle = (q) => ({
  x: (c() >= 5 ? q.to : q.from) + 'px',
  opacity: c() >= 5 ? 1 : 0,
  transition: c() >= 5 ? `opacity ${FADE} 0.6s, x ${MOVE} 1.4s` : 'opacity 0.1s',
})
const cellStyle = () => ({ opacity: c() >= 5 ? 1 : 0, transition: c() >= 5 ? `opacity ${FADE} 2.2s` : 'opacity 0.1s' })
const steps = ['Wall time', 'Computing', 'Waiting on memory', 'Busy while waiting', 'Counters give totals only', 'Same time, sorted by kind']
</script>

<template>
  <svg class="dg ovov" viewBox="0 0 1760 660" width="1760" height="660">
    <defs>
      <pattern id="ovov-stripe" width="18" height="18" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
        <rect width="18" height="18" fill="#adf0c7" />
        <rect width="9" height="18" fill="#6eea9e" />
      </pattern>
      <marker id="ovov-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0,0 L10,5 L0,10 z" fill="#333333" />
      </marker>
    </defs>

    <!-- MPI boundary -->
    <text :x="XB" y="32" text-anchor="middle" class="lb">MPI boundary</text>
    <line class="bnd fd" :style="{ opacity: c() === 4 ? 0 : 1 }" :x1="XB" y1="42" :x2="XB" :y2="MEM_Y + LH + 14" />
    <line class="bnd fd" :style="on(5)" :x1="XB" :y1="AX_Y + 50" :x2="XB" :y2="CELL_Y + CELL_H + 14" />

    <!-- wall time bar -->
    <text :x="X0 - 20" :y="WALL_Y + WALL_H / 2 + 9" text-anchor="end" class="ln">one iteration</text>
    <rect :x="X0" :y="WALL_Y" :width="OUT" :height="WALL_H" fill="#e7e7e7" class="bx" />
    <rect :x="XB" :y="WALL_Y" :width="IN" :height="WALL_H" fill="#aeacac" class="bx" />
    <text :x="X0 + OUT / 2" :y="WALL_Y + WALL_H / 2 + 9" text-anchor="middle" class="lb">outside MPI</text>
    <text :x="XB + IN / 2" :y="WALL_Y + WALL_H / 2 + 9" text-anchor="middle" class="lb">inside MPI</text>

    <!-- lanes: names and empty tracks -->
    <g class="fd" :style="on(1)">
      <text :x="X0 - 20" :y="EXE_Y + LH / 2 + 9" text-anchor="end" class="ln">CPU executing</text>
      <rect :x="X0" :y="EXE_Y" :width="OUT + IN" :height="LH" class="trk" />
    </g>
    <g class="fd" :style="on(2)">
      <text :x="X0 - 20" :y="MEM_Y + LH / 2 + 9" text-anchor="end" class="ln">memory request pending</text>
      <rect :x="X0" :y="MEM_Y" :width="OUT + IN" :height="LH" class="trk" />
    </g>

    <!-- segments (collapse into totals in step 4) -->
    <rect v-for="(s, i) in exeSegs" :key="'e' + i" class="bx" fill="#6eea9e"
      :style="segStyle(s, i, exeOff, EXE_Y, c() >= (i === exeSegs.length - 1 ? 3 : 1))" />
    <rect v-for="(s, i) in MEM" :key="'m' + i" class="bx" fill="#adf0c7"
      :style="segStyle(s, i, memOff, MEM_Y, c() >= 2)" />

    <rect class="bx" fill="#6eea9e" :x="X0" :y="EXE_Y" :width="exeTot" :height="LH" :style="totStyle()" />
    <rect class="bx" fill="#adf0c7" :x="X0" :y="MEM_Y" :width="memTot" :height="LH" :style="totStyle()" />

    <!-- step 2: one overlap -->
    <g class="fd" :style="only(2)">
      <rect :x="X0 + HL[0] - 6" :y="EXE_Y - 10" :width="len(HL) + 12" :height="MEM_Y + LH - EXE_Y + 20" class="hl" />
      <text :x="X0 + (HL[0] + HL[1]) / 2" :y="NOTE_Y" text-anchor="middle" class="ac">both at once</text>
    </g>
    <!-- step 3: busy while waiting -->
    <g class="fd" :style="only(3)">
      <rect :x="X0 + SPIN[0] - 6" :y="EXE_Y - 8" :width="len(SPIN) + 12" :height="LH + 16" class="hl" />
      <text :x="XB + IN / 2" :y="NOTE_Y" text-anchor="middle" class="ac">waiting for network</text>
    </g>
    <text class="lb fd" :style="{ opacity: c() === 3 ? 1 : 0 }" :x="X0 + (SPIN[0] + SPIN[1]) / 2" :y="EXE_Y + LH / 2 + 9" text-anchor="middle">polling</text>

    <!-- time axis -->
    <g class="fd" :style="{ opacity: c() === 4 ? 0 : 1 }">
    <line :x1="X0" :y1="AX_Y" :x2="X1 + 4" :y2="AX_Y" stroke="#333333" stroke-width="2" marker-end="url(#ovov-arrow)" />
    <text :x="X1" :y="AX_Y + 36" text-anchor="end" class="lb">time</text>
    </g>

    <!-- step 4: counter totals -->
    <g class="fd" :style="only(4)">
      <text :x="TX" :y="WALL_Y + WALL_H / 2 + 9" class="ln">counter totals</text>
      <text :x="TX" :y="EXE_Y + LH / 2 + 9" class="ac">busy cycles</text>
      <text :x="TX" :y="MEM_Y + LH / 2 + 9" class="ac">memory pending cycles</text>
      <text :x="X0" :y="NOTE_Y" class="ac">same lengths, positions lost</text>
    </g>

    <!-- step 5: three exclusive cells plus inside MPI -->
    <rect v-for="(q, i) in pieces" :key="'p' + i" :y="CELL_Y" :width="q.w" :height="CELL_H" :fill="q.f" class="bx" :style="pieceStyle(q)" />
    <text class="ln fd" :style="on(5)" :x="X0 - 20" :y="CELL_Y + CELL_H / 2 + 9" text-anchor="end">sorted by kind</text>
    <g :style="cellStyle()">
      <rect v-for="(cl, i) in cells" :key="'c' + i" :x="cl.x" :y="CELL_Y" :width="cl.w" :height="CELL_H" :fill="cl.f" class="bx" />
      <rect :x="XB" :y="CELL_Y" :width="IN" :height="CELL_H" fill="#aeacac" class="bx" />
      <text v-for="(cl, i) in cells" :key="'ct' + i" :x="cl.x + cl.w / 2" :y="CELL_Y + CELL_H / 2 + 9" text-anchor="middle" class="lb">{{ cl.t }}</text>
      <text :x="XB + IN / 2" :y="CELL_Y + CELL_H / 2 + 9" text-anchor="middle" class="lb">inside MPI</text>
      <text :x="X0" :y="CELL_Y + CELL_H + 40" class="lb mu">same lengths as above, sum = outside MPI</text>
    </g>
    <rect class="hl" :style="cellStyle()" :x="cells[1].x - 2" :y="CELL_Y - 8" :width="cells[1].w + 4" :height="CELL_H + 16" />

    <text x="1750" y="648" text-anchor="end" class="lb mu">Step {{ c() + 1 }} of {{ N + 1 }}&#160;&#160;{{ steps[c()] }}</text>
  </svg>
</template>

<style scoped>
.ovov { width: 1760px; max-width: 100%; }
.ovov .lb { font-family: var(--tb-sans); font-size: 24px; }
.ovov .ln { font-family: var(--tb-sans); font-size: 24px; font-weight: 600; }
.ovov .mu { fill: var(--tb-mut); }
.ovov .ac { font-family: var(--tb-sans); font-size: 24px; font-weight: 600; fill: var(--accent-text, var(--accent)); }
.ovov .bx { stroke: #1a1a1a; stroke-width: 2; }
.ovov .trk { fill: none; stroke: #aeacac; stroke-width: 2; stroke-dasharray: 6 6; }
.ovov .hl { fill: none; stroke: var(--accent); stroke-width: 4; }
.ovov .bnd { stroke: #333333; stroke-width: 2; stroke-dasharray: 8 6; }
.ovov .fd { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
