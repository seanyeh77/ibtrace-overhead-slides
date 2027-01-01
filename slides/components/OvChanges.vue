<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview deck: the machine and the six changes behind the 18 cases (3 programs x 6 changes) of the prediction test.
// docs/model/V6_EVAL_DATA.md sections 1b to 1d in seanyeh77/ibtrace: 4 nodes x 4 ranks, one core and one NIC per rank,
// the cause placed on rank 1 of node 1 (all 16 ranks for the NIC settings). NICs 1 to 8 here are mlx5_0, 3, 4, 5
// (beside CPU 1) and 6, 7, 8, 9 (beside CPU 2); the ranks use NICs 1, 2, 5, 6.
// change 0: the machine; click 1 lists the six changes. change 1 to 6: one slide each, before the change on the left and
// after it on the right; click 1 shows the measured saving of the three programs, click 2 the predicted one.
// Savings: docs/model/V6_EVAL.md section 2 (model v6), ms, median of 10 untraced runs and its 95 % interval.
const props = defineProps({ change: { type: Number, default: 0 } })
const clk = useClicks('OvChanges:' + props.change)
const s = computed(() => props.change)
const DATA = {
  1: { min: 0, max: 2400, step: 400, rows: [['MG', 321.61, 309.79, 355.29, 220.21], ['LU', 1671.67, 1648.25, 1686.76, 1560.10], ['BT', 2139.97, 2114.36, 2166.47, 2029.71]] },
  2: { min: -100, max: 200, step: 50, rows: [['MG', 23.77, -24.73, 64.48, 0.39], ['LU', -25.68, -52.06, -1.37, 9.14], ['BT', -16.86, -38.94, 14.15, 1.23]] },
  3: { min: -100, max: 200, step: 50, rows: [['MG', 8.70, -22.82, 47.22, 10.28], ['LU', 6.03, -18.76, 47.07, 116.42], ['BT', 16.60, -18.04, 70.53, 41.41]] },
  4: { min: 0, max: 900, step: 100, rows: [['MG', 371.50, 324.06, 403.35, null], ['LU', 404.01, 379.48, 474.21, null], ['BT', 626.41, 532.08, 704.41, 501.49]] },
  5: { min: 0, max: 900, step: 100, rows: [['MG', 468.78, 421.22, 521.10, null], ['LU', 548.90, 529.36, 613.29, null], ['BT', 760.87, 677.80, 846.35, 615.84]] },
  6: { min: -100, max: 200, step: 50, rows: [['MG', -10.69, -50.68, 14.53, 0], ['LU', 4.10, -17.75, 42.25, 0], ['BT', 4.52, -34.45, 47.02, 0]] },
}
const D = DATA[props.change]
const GX = 90, GE = 960, GY = 606, GR = 54
const gx = (v) => GX + ((v - D.min) / (D.max - D.min)) * (GE - GX)
const ticks = D ? Array.from({ length: (D.max - D.min) / D.step + 1 }, (_, i) => D.min + i * D.step) : []
const num = (v) => `${Math.round(v) < 0 ? '−' : ''}${Math.abs(Math.round(v))}`
const list = ['CPU shared', 'far from the NIC', 'NIC busy', '8 NICs to 4', '8 NICs to 2', 'control']
const PX = [0, 664], CW = 290, CX = [0, 310], CY = 122, CH = 176
const CORE = 84, KY = 176, KH = 104, NY = 420, NW = 62, NH = 54
const coreX = (cpu, k) => CX[cpu] + 10 + k * 93
const nicX = (n) => CX[n > 4 ? 1 : 0] + 8 + ((n - 1) % 4) * 71
const text = [
  ['', 'machine 1 of 4, nothing added', ''],
  ['', 'an empty loop on the core of rank 1', 'the loop on the next core'],
  ['', 'rank 1 and its memory at CPU 2', 'rank 1 back beside its NIC'],
  ['', 'another program fills the NIC of rank 1', 'that program stopped'],
  ['', 'every rank uses all 8 NICs', 'every rank uses the 4 beside its CPU'],
  ['', 'every rank uses all 8 NICs', 'every rank uses 2 beside its CPU'],
  ['', 'another program fills NICs no rank uses', 'that program stopped'],
]
const many = computed(() => s.value === 4 || s.value === 5)
const view = computed(() => [0, 1].map((side) => {
  const n = s.value, far = n === 2 && side === 0
  const links = []
  const r1 = far ? coreX(1, 2) : coreX(0, 1)
  const to = !many.value ? [2] : side === 0 ? [1, 2, 3, 4, 5, 6, 7, 8] : n === 4 ? [1, 2, 3, 4] : [1, 2]
  to.forEach((k) => links.push({ x: r1 + CORE / 2, k, one: true }))
  if (!many.value) links.push({ x: coreX(0, 0) + CORE / 2, k: 1 }, { x: coreX(1, 0) + CORE / 2, k: 5 }, { x: coreX(1, 1) + CORE / 2, k: 6 })
  return {
    far, links,
    share: n === 1 && side === 0, next: n === 1 && side === 1,
    busy: side === 0 && n === 3 ? [2, 3] : side === 0 && n === 6 ? [3, 4] : null,
  }
}))
const show = (v) => ({ opacity: v ? 1 : 0 })
</script>

<template>
  <svg class="dg ovch" viewBox="-2 38 1268 764" width="1268" height="764">
    <g v-for="(v, side) in view" :key="side" :transform="`translate(${PX[side]} 0)`" class="fade" :style="show(side === 0 || s > 0)">
      <text x="0" y="66" class="lab">{{ s === 0 ? 'the machine' : side ? 'after the change' : 'before the change' }}</text>
      <text x="0" y="100" class="cap">{{ text[s][side + 1] }}</text>
      <g v-for="cpu in [0, 1]" :key="cpu">
        <rect :x="CX[cpu]" :y="CY" :width="CW" :height="CH" class="bx cpu" />
        <text :x="CX[cpu] + 12" :y="CY + 36" class="cap">CPU {{ cpu + 1 }}</text>
        <rect v-for="k in [0, 1, 2]" :key="k" :x="coreX(cpu, k)" :y="KY" :width="CORE" :height="KH" class="bx core" />
      </g>
      <g v-for="([cpu, k, r]) in [[0, 0, 0], [1, 0, 2], [1, 1, 3]]" :key="r">
        <rect :x="coreX(cpu, k)" :y="KY" :width="CORE" :height="KH" class="bx rank" />
        <text :x="coreX(cpu, k) + CORE / 2" :y="KY + KH / 2 + 8" text-anchor="middle" class="lab">rank {{ r }}</text>
      </g>
      <g class="fade" :style="show(!v.far)">
        <rect :x="coreX(0, 1)" :y="KY" :width="CORE" :height="KH" class="bx rank one" />
        <text :x="coreX(0, 1) + CORE / 2" :y="KY + (v.share ? 34 : KH / 2 + 8)" text-anchor="middle" class="lab">rank 1</text>
      </g>
      <g class="fade" :style="show(v.far)">
        <rect :x="coreX(1, 2)" :y="KY" :width="CORE" :height="KH" class="bx rank one" />
        <text :x="coreX(1, 2) + CORE / 2" :y="KY + KH / 2 + 8" text-anchor="middle" class="lab">rank 1</text>
      </g>
      <g class="fade" :style="show(v.share)">
        <rect :x="coreX(0, 1)" :y="KY + KH / 2" :width="CORE" :height="KH / 2" class="bx load" />
        <text :x="coreX(0, 1) + CORE / 2" :y="KY + KH * 0.75 + 8" text-anchor="middle" class="lab">loop</text>
      </g>
      <g class="fade" :style="show(v.next)">
        <rect :x="coreX(0, 2)" :y="KY" :width="CORE" :height="KH" class="bx load" />
        <text :x="coreX(0, 2) + CORE / 2" :y="KY + KH / 2 + 8" text-anchor="middle" class="lab">loop</text>
      </g>
      <line v-for="l in v.links" :key="`${s}-${l.x}-${l.k}`" :x1="l.x" :y1="KY + KH" :x2="nicX(l.k) + NW / 2" :y2="NY" class="link" :class="{ hot: l.one && s > 0 }" />
      <g v-for="n in 8" :key="n">
        <rect :x="nicX(n)" :y="NY" :width="NW" :height="NH" class="bx nic" :class="{ load: v.busy && v.busy.includes(n) }" />
        <text :x="nicX(n) + NW / 2" :y="NY + 35" text-anchor="middle" class="lab">{{ n }}</text>
      </g>
      <text x="8" :y="NY + NH + 34" class="cap fade" :style="show(!v.busy)">{{ many ? 'lines drawn for rank 1, all 16 ranks do the same' : 'NICs 1 to 4 beside CPU 1, 5 to 8 beside CPU 2' }}</text>
      <text x="8" :y="NY + NH + 34" class="cap fade" :style="show(!!v.busy)">{{ s === 6 ? 'NIC 3 sends to NIC 4 at 391 Gb/s' : 'NIC 2 sends to NIC 3 at 391 Gb/s' }}</text>
    </g>
    <g class="fade" :style="show(s === 0)">
      <text :x="PX[1]" y="100" class="cap">the other three machines have the same layout</text>
      <g v-for="k in [0, 1, 2]" :key="k">
        <rect :x="PX[1]" :y="CY + k * 124" width="600" height="104" class="bx rank" />
        <text :x="PX[1] + 24" :y="CY + k * 124 + 60" class="lab">machine {{ k + 2 }}: ranks {{ 4 * k + 4 }} to {{ 4 * k + 7 }}</text>
      </g>
    </g>
    <g v-if="s === 0" class="fade" :style="show(clk >= 1)">
      <text x="0" y="584" class="head">3 programs (MG, LU, BT) × 6 changes = 18 cases</text>
      <text v-for="(c, i) in list" :key="c" :x="(i % 3) * 420" :y="634 + Math.floor(i / 3) * 44" class="lab">({{ i + 1 }}) {{ c }}</text>
    </g>
    <g v-else>
      <text x="0" y="570" class="lab">time saved by the change, ms</text>
      <g class="fade" :style="show(clk >= 1)">
        <circle cx="390" cy="562" r="9" class="mdot" /><text x="408" y="570" class="cap">measured, 95 % interval</text>
        <text x="1110" y="570" text-anchor="end" class="lab">measured</text>
      </g>
      <g class="fade" :style="show(clk >= 2)">
        <path d="M 700 551 l 11 11 l -11 11 l -11 -11 z" class="pdia" /><text x="720" y="570" class="cap">predicted</text>
        <text x="1262" y="570" text-anchor="end" class="key">predicted</text>
      </g>
      <line v-for="k in ticks" :key="k" :x1="gx(k)" :x2="gx(k)" :y1="GY - 18" :y2="GY + 3 * GR - 24" class="grid" :class="{ zero: k === 0 }" />
      <text v-for="k in ticks" :key="'t' + k" :x="gx(k)" :y="GY + 3 * GR + 6" text-anchor="middle" class="cap">{{ num(k) }}</text>
      <g v-for="([p, m, lo, hi, q], i) in D.rows" :key="p">
        <text x="0" :y="GY + i * GR + 16" class="lab">{{ p }}</text>
        <g class="fade" :style="show(clk >= 1)">
          <rect :x="gx(lo)" :y="GY + i * GR - 5" :width="gx(hi) - gx(lo)" height="8" class="mbar" />
          <circle :cx="gx(m)" :cy="GY + i * GR - 1" r="9" class="mdot" />
          <text x="1110" :y="GY + i * GR + 16" text-anchor="end" class="lab">{{ num(m) }} ms</text>
        </g>
        <g class="fade" :style="show(clk >= 2)">
          <path v-if="q !== null" :d="`M ${gx(q)} ${GY + i * GR + 9} l 11 11 l -11 11 l -11 -11 z`" class="pdia" />
          <text x="1262" :y="GY + i * GR + 16" text-anchor="end" :class="q === null ? 'cap' : 'key'">{{ q === null ? 'no value' : num(q) + ' ms' }}</text>
        </g>
      </g>
    </g>
  </svg>
</template>

<style scoped>
.ovch { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.head { font-size: 28px; font-weight: 600; fill: var(--tb-teal); }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.bx { stroke: #1a1a1a; stroke-width: 2; }
.cpu { fill: #ffffff; }
.core { fill: #ffffff; stroke: #aeacac; stroke-dasharray: 6 5; }
.rank { fill: #adf0c7; }
.one { fill: #6eea9e; }
.nic { fill: #e7e7e7; transition: fill var(--mo-fade) var(--mo-ease); }
.load { fill: #f3c9a5; }
.link { stroke: #aeacac; stroke-width: 2; }
.link.hot { stroke: var(--tb-teal); stroke-width: 3; }
.key { font-size: 24px; font-weight: 600; fill: var(--tb-teal); }
.grid { stroke: #e7e7e7; stroke-width: 1.5; }
.grid.zero { stroke: #aeacac; stroke-width: 2.5; }
.mdot { fill: var(--tb-ink); }
.mbar { fill: #aeacac; }
.pdia { fill: #ffffff; stroke: var(--tb-teal); stroke-width: 3.5; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
