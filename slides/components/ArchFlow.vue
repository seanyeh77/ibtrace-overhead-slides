<script setup>
import { computed, useId } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Archetype C: boxes on a grid joined by elbowed arrows, revealed and highlighted per click.
// Generalizes AdvFlow (pipeline, current step outlined in the accent, "Step x of y"),
// OvArch / ArchDiagram (boxes and links appearing per click) and FlowDg.
//
// Props
//   nodes   [{ id, title, sub?, col, row, span?, fill?, at?, hot? }]
//           col, row: grid cell (0-based); span: columns the box covers (default 1);
//           sub: second line (string) under the title;
//           fill: 'outer' | 'base' | 'svc' (default) | 'bar';
//           at: click on which the box appears (default 0);
//           hot: steps at which its border is the accent (default [at], off with :highlight="false")
//   edges   [{ from, to, label?, at?, both? }]: an arrow from one box to another; it appears with
//           the later of its two boxes, or at `at`. Same row: straight across; same column: straight
//           down or up; otherwise down, across, down. both: arrowheads at both ends
//   steps   step names, one per click state; shows "Step x of y  name" under the diagram
//   cellW, cellH, gapX, gapY   box size and spacing in px (default 300, 84, 120, 44)
//   width   viewBox width (1264 next to a note column, 1760 without); the grid is centred
//   id      key for useClicks when the same slide has two instances
//
// Example
//   <ArchFlow :nodes="[
//     { id: 'a', title: 'MPI program', col: 0, row: 0, fill: 'base' },
//     { id: 'b', title: 'Traced run', sub: 'ibtrace record', col: 0, row: 1, at: 1 },
//   ]" :edges="[{ from: 'a', to: 'b' }]" :steps="['Program', 'Trace']" />
const props = defineProps({
  nodes: { type: Array, required: true },
  edges: { type: Array, default: () => [] },
  steps: { type: Array, default: () => [] },
  highlight: { type: Boolean, default: true },
  cellW: { type: Number, default: 300 },
  cellH: { type: Number, default: 84 },
  gapX: { type: Number, default: 120 },
  gapY: { type: Number, default: 44 },
  width: { type: Number, default: 1264 },
  id: { type: String, default: '' },
})
const clk = useClicks('ArchFlow:' + props.id + ':' + props.nodes.map((n) => n.id).join('|'))
const s = computed(() => (props.steps.length ? Math.min(clk.value, props.steps.length - 1) : clk.value))
const mid = 'archflow-' + useId().replace(/[^A-Za-z0-9_-]/g, '')

const PX = props.cellW + props.gapX, PY = props.cellH + props.gapY
const cols = Math.max(...props.nodes.map((n) => n.col + (n.span || 1)))
const rows = Math.max(...props.nodes.map((n) => n.row + 1))
const GW = cols * PX - props.gapX
const OX = Math.max(0, (props.width - GW) / 2)
const byId = Object.fromEntries(props.nodes.map((n) => [n.id, n]))
const geo = (n) => {
  const w = (n.span || 1) * PX - props.gapX
  const x = OX + n.col * PX, y = n.row * PY
  return { x, y, w, h: props.cellH, cx: x + w / 2, cy: y + props.cellH / 2 }
}
const GH = rows * PY - props.gapY
const H = GH + (props.steps.length ? 64 : 0)

const fills = { outer: '#aeacac', base: '#e7e7e7', svc: '#adf0c7', bar: '#6eea9e' }
const nodeAt = (n) => n.at ?? 0
const on = (k) => ({ opacity: s.value >= k ? 1 : 0 })
const isHot = (n) => props.highlight && (n.hot ?? [nodeAt(n)]).includes(s.value)

// elbowed route between box edges; returns points and where the label goes
const route = (e) => {
  const a = geo(byId[e.from]), b = geo(byId[e.to])
  let pts
  if (a.y === b.y) {
    const ltr = b.x > a.x
    pts = [[ltr ? a.x + a.w : a.x, a.cy], [ltr ? b.x : b.x + b.w, b.cy]]
  } else if (Math.abs(a.cx - b.cx) < 1 || (b.x < a.x + a.w && a.x < b.x + b.w && a.col === b.col)) {
    const down = b.y > a.y
    pts = [[a.cx, down ? a.y + a.h : a.y], [a.cx, down ? b.y : b.y + b.h]]
  } else {
    const down = b.y > a.y
    const y0 = down ? a.y + a.h : a.y, y1 = down ? b.y : b.y + b.h
    const ym = down ? b.y - props.gapY / 2 : b.y + b.h + props.gapY / 2
    pts = [[a.cx, y0], [a.cx, ym], [b.cx, ym], [b.cx, y1]]
  }
  // label on the longest segment: above it when horizontal, to its right when vertical
  let best = 0, len = -1
  for (let i = 0; i < pts.length - 1; i++) {
    const l = Math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1])
    if (l > len) { len = l; best = i }
  }
  const [p, q] = [pts[best], pts[best + 1]]
  const horiz = p[1] === q[1]
  const lab = horiz ? { x: (p[0] + q[0]) / 2, y: p[1] - 12, anchor: 'middle' } : { x: p[0] + 12, y: (p[1] + q[1]) / 2 + 8, anchor: 'start' }
  return { d: pts.map((t) => t.join(',')).join(' '), lab }
}
const routes = props.edges.map(route)
const edgeAt = (e) => Math.max(nodeAt(byId[e.from]), nodeAt(byId[e.to]), e.at ?? 0)
const stepText = computed(() => (props.steps.length ? `Step ${s.value + 1} of ${props.steps.length}: ${props.steps[s.value]}` : ''))
</script>

<template>
  <svg class="dg arch" :viewBox="`-10 -10 ${width + 10} ${H + 20}`" :width="width" :height="H + 10">
    <defs>
      <marker :id="mid" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse">
        <path d="M0,0 L10,5 L0,10 z" class="head" />
      </marker>
    </defs>

    <g v-for="(e, k) in edges" :key="'e' + k" class="fade" :style="on(edgeAt(e))">
      <polyline :points="routes[k].d" class="link" :marker-end="`url(#${mid})`" :marker-start="e.both ? `url(#${mid})` : null" />
      <text v-if="e.label" :x="routes[k].lab.x" :y="routes[k].lab.y" :text-anchor="routes[k].lab.anchor" class="cap">{{ e.label }}</text>
    </g>

    <g v-for="n in nodes" :key="n.id" class="fade" :style="on(nodeAt(n))">
      <rect :x="geo(n).x" :y="geo(n).y" :width="geo(n).w" :height="geo(n).h" class="box" :class="{ hot: isHot(n) }"
        :style="{ fill: fills[n.fill || 'svc'] }" />
      <text :x="geo(n).cx" :y="geo(n).cy + (n.sub ? -6 : 9)" text-anchor="middle" class="lab">{{ n.title }}</text>
      <text v-if="n.sub" :x="geo(n).cx" :y="geo(n).cy + 26" text-anchor="middle" class="in">{{ n.sub }}</text>
    </g>

    <text v-if="steps.length" :x="width" :y="H - 12" text-anchor="end" class="cap">{{ stepText }}</text>
  </svg>
</template>

<style scoped>
/* shared archetype look: same block in ArchCells, ArchCompare, ArchFlow, ArchRanks */
.arch { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.in { font-size: 24px; fill: var(--tb-ink); }
.box { stroke: #1a1a1a; stroke-width: 2; transition: stroke var(--mo-fade) var(--mo-ease), stroke-width var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
/* archetype-specific */
.box.hot { stroke: var(--tb-teal); stroke-width: 5; }
.link { fill: none; stroke: #333333; stroke-width: 2; }
.head { fill: #333333; }
</style>
