<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Archetype B: one row per item on a shared ratio axis; every value starts at the baseline and
// moves to its measured value on its click, staggered. Generalizes AdvStakes (two series of dots),
// the bar half of OvPlacement (rows revealed one per click, current row in the accent) and
// OvPredict (dots moving from the zero line).
//
// Props
//   rows       [{ label, values: [v per series], text: [label per series]?, at?, hot?: [steps] }]
//              text: the value label (default: the value with `digits` and `suffix`);
//              at: click from which this row's values show (default 0);
//              hot: steps at which the row is drawn in the accent (bar mode)
//              a value of null leaves that series out of the row (nothing drawn, e.g. not measured)
//   series     [{ name, at, color: 'accent' | 'muted' }]: a series moves on click `at`;
//              the name is shown in the legend row above the chart from that click on
//   mode       'dot' (dot on a thin bar, default) or 'bar' (thick bar, label at its end)
//   min, max   axis range; ticks: values with a tick line and label; tickSuffix (default '×')
//   base       baseline value (default 1); baseLabel: label above the baseline
//   lowLabel, highLabel   words under the two ends of the axis, e.g. 'faster', 'slower'
//   digits, suffix        default value label format (2, '×')
//   width      viewBox width (1264 next to a note column, 1760 without); labelW: label column
//   id         key for useClicks when the same slide has two instances
//
// Example (values from AdvStakes: runtime relative to the default, MG and BT)
//   <ArchCompare :series="[{ name: 'spread', at: 1 }, { name: 'near the NIC', at: 2, color: 'muted' }]"
//     :rows="[{ label: 'MG', values: [0.4, 1.5523] }, { label: 'BT', values: [0.814, 1.24158] }]"
//     :min="0.3" :max="1.8" :ticks="[0.5, 1, 1.5]" base-label="default = 1" />
const props = defineProps({
  rows: { type: Array, required: true },
  series: { type: Array, default: () => [{ name: '', at: 1, color: 'accent' }] },
  mode: { type: String, default: 'dot' },
  min: { type: Number, required: true },
  max: { type: Number, required: true },
  ticks: { type: Array, default: () => [] },
  tickSuffix: { type: String, default: '×' },
  base: { type: Number, default: 1 },
  baseLabel: { type: String, default: '' },
  lowLabel: { type: String, default: '' },
  highLabel: { type: String, default: '' },
  digits: { type: Number, default: 2 },
  suffix: { type: String, default: '×' },
  width: { type: Number, default: 1264 },
  labelW: { type: Number, default: 220 },
  id: { type: String, default: '' },
})
const clk = useClicks('ArchCompare:' + props.id + ':' + props.rows.map((r) => r.label).join('|'))
const s = () => clk.value

const NS = props.series.length
const bar = props.mode === 'bar'
const X0 = props.labelW + 30, X1 = props.width - (bar ? 260 : 40)
const x = (v) => X0 + ((v - props.min) / (props.max - props.min)) * (X1 - X0)
const XB = x(props.base)
const hasLegend = props.series.some((t) => t.name)
const LEG = hasLegend ? 44 : 0
const TOPB = LEG + (props.baseLabel ? 44 : 0)
const ROW = bar ? 76 : NS > 1 ? 80 : 64
const Y0 = TOPB + 20 + ROW / 2
const y = (i) => Y0 + i * ROW
const yEnd = y(props.rows.length - 1) + ROW / 2
const hasAxis = props.ticks.length || props.lowLabel || props.highLabel
const H = yEnd + (hasAxis ? 48 : 0)
const lane = (i, k) => y(i) + (NS > 1 && !bar ? (k - (NS - 1) / 2) * 32 : 0)
const BH = bar ? 44 : 10

const shown = (r, k) => r.values[k] != null && s() >= Math.max(props.series[k].at ?? 1, r.at ?? 0)
const anyShown = (r) => props.series.some((_, k) => shown(r, k))
const vx = (r, k) => (shown(r, k) ? x(r.values[k]) : XB)
const label = (r, k) => (r.text && r.text[k] != null ? r.text[k] : `${Number(r.values[k]).toFixed(props.digits)}${props.suffix}`)
const right = (r, k) => bar || r.values[k] >= props.base
const hot = (r) => (r.hot || []).includes(s())
const color = (k) => (props.series[k].color === 'muted' ? 'c-mut' : 'c-acc')
const barStyle = (r, k, i) => {
  const xe = vx(r, k)
  return { x: `${Math.min(XB, xe)}px`, width: `${Math.abs(xe - XB)}px`, ...(bar ? { opacity: shown(r, k) ? 1 : 0 } : {}), ...delay(i) }
}
const delay = (i) => ({ transitionDelay: `calc(var(--mo-move) * ${i} / 10)` })
// legend entries laid out from left, each width estimated from its text
const legX = []
{
  let at = X0
  for (const t of props.series) { legX.push(at); at += 46 + [...(t.name || '')].reduce((w, ch) => w + (ch > '\u2fff' ? 24 : 13), 0) + 48 }
}
</script>

<template>
  <svg class="dg arch" :viewBox="`-10 -10 ${width + 10} ${H + 20}`" :width="width" :height="H + 10">
    <g v-for="(t, k) in series" :key="'lg' + k" class="fade" :class="color(k)" :style="{ opacity: t.name && s() >= (t.at ?? 1) ? 1 : 0 }">
      <circle :cx="legX[k] + 12" cy="20" r="11" class="dot" />
      <text :x="legX[k] + 34" y="29" class="cap">{{ t.name }}</text>
    </g>
    <text v-if="baseLabel" :x="XB" :y="LEG + 28" text-anchor="middle" class="cap">{{ baseLabel }}</text>

    <line v-for="t in ticks" :key="'g' + t" :x1="x(t)" :x2="x(t)" :y1="TOPB + 8" :y2="yEnd" class="grid" />
    <line :x1="XB" :x2="XB" :y1="TOPB + 8" :y2="yEnd" class="base" />
    <text v-for="t in ticks" :key="'t' + t" :x="x(t)" :y="H - 6" text-anchor="middle" class="cap">{{ t }}{{ tickSuffix }}</text>
    <text v-if="lowLabel" :x="X0" :y="H - 6" class="cap">{{ lowLabel }}</text>
    <text v-if="highLabel" :x="X1" :y="H - 6" text-anchor="end" class="cap">{{ highLabel }}</text>

    <g v-for="(r, i) in rows" :key="r.label">
      <text :x="labelW" :y="y(i) + 9" text-anchor="end" class="lab" :class="{ hot: hot(r) }">{{ r.label }}</text>
      <g v-for="(t, k) in series" :key="k" :class="[color(k), { hot: hot(r) }]">
        <rect class="bar mv" :class="{ thick: bar }" :y="lane(i, k) - BH / 2" :height="BH" :style="barStyle(r, k, i)" />
        <g class="mv" :style="{ transform: `translateX(${vx(r, k)}px)`, opacity: shown(r, k) ? 1 : 0, ...delay(i) }">
          <circle v-if="!bar" class="dot" r="11" cx="0" :cy="lane(i, k)" />
          <text class="val" :x="right(r, k) ? (bar ? 16 : 22) : -22" :y="lane(i, k) + 9" :text-anchor="right(r, k) ? 'start' : 'end'">{{ label(r, k) }}</text>
        </g>
      </g>
      <circle v-if="!bar" class="dflt fade" r="9" :cx="XB" :cy="y(i)" :style="{ opacity: anyShown(r) ? 0 : 1 }" />
    </g>
  </svg>
</template>

<style scoped>
/* shared archetype look: same block in ArchCells, ArchCompare, ArchFlow, ArchRanks */
.arch { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); transition: fill var(--mo-fade) var(--mo-ease); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.mv { transition: transform var(--mo-move) var(--mo-ease), x var(--mo-move) var(--mo-ease),
  width var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease), fill var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
/* archetype-specific */
.base { stroke: var(--tb-ink); stroke-width: 2; }
.grid { stroke: var(--tb-rule); stroke-width: 1.5; }
.dflt { fill: #aeacac; }
.val { font-size: 24px; font-weight: 600; font-variant-numeric: tabular-nums; transition: fill var(--mo-fade) var(--mo-ease); }
.c-acc .dot, .c-acc .val { fill: var(--tb-teal); }
.c-acc .bar { fill: var(--tb-teal); opacity: 0.35; }
.c-mut .dot, .c-mut .val { fill: var(--tb-mut); }
.c-mut .bar { fill: var(--tb-mut); opacity: 0.35; }
.bar.thick { fill: #aeacac; opacity: 1; stroke: #1a1a1a; stroke-width: 2; }
.hot .bar.thick { fill: var(--tb-teal); }
.bar.thick ~ g .val { fill: var(--tb-mut); }
.hot .bar.thick ~ g .val, .lab.hot { fill: var(--tb-teal); }
</style>
