<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Measured vs predicted speed-up per test group (model v6).
// Values from seanyeh77/ibtrace docs/model/V6_EVAL.md, section 2:
//   measured = median ΔT over runs, lo/hi = 95 % interval, predicted = model v6 ΔT (ms, positive = faster).
// Step 0: rows at the 0 line. Step 1: measured dots + intervals move to their values.
// Step 2: predicted markers move to theirs; 'no prediction' / 'model error' fade in.
// Step 3: a thin connector shows the gap between measured and predicted.
const props = defineProps({
  rows: { type: Array, required: true }, // { label, measured, lo, hi, predicted, status: 'ok'|'none'|'error' }
  min: { type: Number, default: 0 },
  max: { type: Number, required: true },
  step: { type: Number, required: true },
  // label column: 540 px, about 34 characters
  unit: { type: String, default: 'time saved by the change, ms (negative = slower)' },
})

const clk = useClicks('OvPredict:' + props.rows.map((r) => r.label).join('|'))
const c = () => clk.value

const W = 1760, X0 = 580, X1 = 1630
const x = (v) => X0 + ((v - props.min) / (props.max - props.min)) * (X1 - X0)
const XZ = computed(() => x(0))
const ROW = 84, Y0 = 130, LANE = 16
const y = (i) => Y0 + i * ROW
const yEnd = computed(() => y(props.rows.length - 1) + 44)
const H = computed(() => yEnd.value + 110)
const ticks = computed(() => {
  const t = []
  for (let v = props.min; v <= props.max + 1e-9; v += props.step) t.push(Math.round(v * 1e6) / 1e6)
  return t
})
const ms = (v) => `${Math.round(v) < 0 ? '−' : ''}${Math.abs(Math.round(v))} ms`

const mX = (r) => (c() >= 1 ? x(r.measured) : XZ.value)
const pX = (r) => (c() >= 2 ? x(r.predicted) : XZ.value)
const hasP = (r) => r.status === 'ok' && r.predicted != null
// interval bar relative to the dot, so dot, bar and label move as one group
const barX = (r) => (c() >= 1 ? x(r.lo) - x(r.measured) : 0)
const barW = (r) => (c() >= 1 ? x(r.hi) - x(r.lo) : 0)
const mLabelX = (r) => (c() >= 1 ? x(r.hi) - x(r.measured) : 0) + 16
// predicted label on the side away from the measured value, unless it would cross the 0 line or the label column
const pLeft = (r) => {
  if (!(r.predicted < r.measured)) return false
  const xp = x(r.predicted), left = xp - 22 - 14 * ms(r.predicted).length
  return left > X0 && !(xp > XZ.value && left < XZ.value + 8)
}
const delay = (i) => ({ transitionDelay: `${i * 90}ms` })
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
// elbow from the measured dot down to the predicted marker
const conn = (r, i) => {
  const a = x(r.measured), b = x(r.predicted), m = y(i) - 3
  return `${a},${y(i) - LANE + 11} ${a},${m} ${b},${m} ${b},${y(i) + LANE - 13}`
}

// legend, top row
const LY = 34
</script>

<template>
  <div class="ovp">
    <svg :viewBox="`0 0 ${W} ${H}`" :width="W" :height="H">
      <!-- legend -->
      <g class="leg">
        <text :x="X0 - 40" :y="LY + 8" text-anchor="end">program and the change made</text>
        <circle :cx="X0 + 10" :cy="LY" r="11" class="mdot" />
        <text :x="X0 + 32" :y="LY + 8">measured, median of runs</text>
        <rect :x="X0 + 360" :y="LY - 5" width="64" height="10" class="mbar" />
        <text :x="X0 + 436" :y="LY + 8">95% interval</text>
        <path :d="`M ${X0 + 640} ${LY - 13} l 13 13 l -13 13 l -13 -13 z`" class="pdia" />
        <text :x="X0 + 664" :y="LY + 8">predicted by model</text>
        <g class="fade" :style="on(3)">
          <line :x1="X0 + 930" :x2="X0 + 990" :y1="LY" :y2="LY" class="conn" />
          <text :x="X0 + 1002" :y="LY + 8">gap</text>
        </g>
      </g>

      <!-- axis -->
      <line v-for="t in ticks" :key="'g' + t" :x1="x(t)" :x2="x(t)" :y1="Y0 - 44" :y2="yEnd" class="grid" />
      <line :x1="XZ" :x2="XZ" :y1="Y0 - 44" :y2="yEnd" class="zero" />
      <text v-for="t in ticks" :key="'t' + t" :x="x(t)" :y="yEnd + 34" text-anchor="middle" class="ax">{{ t < 0 ? '−' + Math.abs(t) : t }}</text>
      <text :x="(X0 + X1) / 2" :y="yEnd + 82" text-anchor="middle" class="ax">{{ unit }}</text>

      <g v-for="(r, i) in rows" :key="r.label">
        <text :x="X0 - 40" :y="y(i) + 10" text-anchor="end" class="name">{{ r.label }}</text>
        <polyline v-if="hasP(r)" class="conn fade" :points="conn(r, i)" :style="on(3)" />

        <!-- measured: dot + 95 % interval + value -->
        <circle class="base" r="9" :cx="XZ" :cy="y(i) - LANE" :style="{ opacity: c() >= 1 ? 0 : 1 }" />
        <g class="mv" :style="{ transform: `translateX(${mX(r)}px)`, ...delay(i), opacity: c() >= 1 ? 1 : 0 }">
          <rect class="mbar mv" :y="y(i) - LANE - 5" height="10" :style="{ x: `${barX(r)}px`, width: `${barW(r)}px`, ...delay(i) }" />
          <circle class="mdot" r="11" cx="0" :cy="y(i) - LANE" />
          <text class="val mval mv" x="0" :y="y(i) - LANE + 8" :style="{ transform: `translateX(${mLabelX(r)}px)`, ...delay(i) }">{{ ms(r.measured) }}</text>
        </g>

        <!-- predicted: hollow diamond + value, or a note -->
        <g v-if="hasP(r)" class="mv" :style="{ transform: `translateX(${pX(r)}px)`, transitionDelay: `${i * 90}ms`, opacity: c() >= 2 ? 1 : 0 }">
          <path :d="`M 0 ${y(i) + LANE - 13} l 13 13 l -13 13 l -13 -13 z`" class="pdia" />
          <text class="val pval" :x="pLeft(r) ? -22 : 22" :y="y(i) + LANE + 8" :text-anchor="pLeft(r) ? 'end' : 'start'">{{ ms(r.predicted) }}</text>
        </g>
        <text v-else class="note fade" :x="XZ + 14" :y="y(i) + LANE + 8"
          :style="{ ...on(2), transitionDelay: `${i * 90}ms` }">{{ r.status === 'error' ? 'model error' : 'no prediction' }}</text>
      </g>
    </svg>
  </div>
</template>

<style scoped>
.ovp { width: 1760px; font-family: "Noto Sans TC", sans-serif; }
svg { display: block; font-family: Inter, "Noto Sans TC", sans-serif; overflow: visible; }
.leg text { font-size: 24px; fill: #6d645a; }
.ax { font-size: 24px; fill: #6d645a; font-variant-numeric: tabular-nums; }
.name { font-size: 30px; font-weight: 600; fill: var(--tb-ink, #171512); }
.grid { stroke: #e7e7e7; stroke-width: 1.5; }
.zero { stroke: #aeacac; stroke-width: 2.5; }
.base { fill: #aeacac; transition: opacity var(--mo-fade) var(--mo-ease); }
.mdot { fill: var(--tb-ink, #171512); }
.mbar { fill: #aeacac; }
.pdia { fill: var(--bg, #fcfbfb); stroke: var(--accent); stroke-width: 3.5; }
.conn { stroke: var(--accent); stroke-width: 2; fill: none; }
.val { font-size: 24px; font-weight: 600; font-variant-numeric: tabular-nums; }
.mval { fill: var(--tb-ink, #171512); }
.pval { fill: var(--accent-text); }
.note { font-size: 24px; fill: #6d645a; }
.mv { transition: transform var(--mo-move) var(--mo-ease), x var(--mo-move) var(--mo-ease),
  width var(--mo-move) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
