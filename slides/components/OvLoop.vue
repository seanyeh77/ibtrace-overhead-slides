<script setup>
import { computed } from 'vue'
import { useClicks } from '../utils/clicks.js'

// Overview deck: how the model turns a trace into a predicted saving. Illustration, made-up lengths.
// Method: docs/model/V4_DESIGN.md section 1 in seanyeh77/ibtrace: the shortest sequence of calls that repeats is one
// loop, a loop starts at its first call, every rank is cut on its own and loop k is matched with loop k of the others.
// Saving = sum over the loops of (slowest rank before) - (slowest rank after), analysis/attribution/v4.py local_gain4.
// Step 0: the calls of one rank. 1: the repeating sequence and the cuts. 2: the time of every rank in each loop.
// 3: the time rank 1 waited for its CPU is taken out. 4: slowest before and after, per loop. 5: the sum.
const clk = useClicks('OvLoop')
const s = computed(() => clk.value)
const on = (n) => ({ opacity: s.value >= n ? 1 : 0 })

const X0 = 120, EDGE = 110, LW = 300, CY = 44, CH = 56
const seq = [['Send', 85], ['Recv', 85], ['Allreduce', 130]]
const calls = [{ t: 'Bcast', x: X0, w: EDGE, k: -1 }]
for (let k = 0, x = X0 + EDGE; k < 3; k++) for (const [t, w] of seq) { calls.push({ t, x, w, k }); x += w }
calls.push({ t: 'Reduce', x: X0 + EDGE + 3 * LW, w: EDGE, k: -1 })
const LX = [0, 1, 2].map((k) => X0 + EDGE + k * LW)
const cuts = [...LX, LX[2] + LW]

// time of each rank in each loop (ms) and, for rank 1, the part spent waiting for the CPU
const T = [[40, 70, 50], [45, 60, 40], [40, 45, 55]], WAIT = [30, 20, 15]
const K = 3.6, RY = (r) => 196 + r * 52, RH = 38
const loops = T.map((t, k) => {
  const before = Math.max(...t), after = Math.max(...t.map((v, r) => (r === 1 ? v - WAIT[k] : v)))
  return { k, t, before, after, save: before - after, a: t.indexOf(before) }
})
const total = loops.reduce((a, l) => a + l.save, 0)
const slowNow = (l, r) => s.value >= 4 && l.t[r] - (r === 1 ? WAIT[l.k] : 0) === l.after
const BOT = RY(2) + RH + 14
</script>

<template>
  <svg class="dg ovlp" viewBox="-2 -2 1266 600" width="1266" height="600">
    <defs>
      <pattern id="ovlp-h" width="12" height="12" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
        <rect width="12" height="12" fill="#ffffff" /><rect width="4" height="12" fill="#aeacac" />
      </pattern>
    </defs>

    <!-- calls of one rank -->
    <text x="0" :y="CY + CH / 2 + 8" class="lab">calls</text>
    <g v-for="(c, i) in calls" :key="i">
      <rect :x="c.x" :y="CY" :width="c.w" :height="CH" class="bx" :class="{ rep: s >= 1 && c.k >= 0 }" />
      <text :x="c.x + c.w / 2" :y="CY + CH / 2 + 8" text-anchor="middle" class="lab">{{ c.t }}</text>
    </g>
    <g class="fade" :style="on(1)">
      <line v-for="x in cuts" :key="x" :x1="x" :x2="x" :y1="CY - 14" :y2="CY + CH + 14" class="cut" />
      <text :x="X0 + EDGE / 2" :y="CY - 18" text-anchor="middle" class="cap">before</text>
      <text v-for="(x, k) in LX" :key="k" :x="x + LW / 2" :y="CY - 18" text-anchor="middle" class="key">loop {{ k + 1 }}</text>
      <text :x="cuts[3] + EDGE / 2" :y="CY - 18" text-anchor="middle" class="cap">after</text>
    </g>

    <!-- time of every rank in each loop -->
    <g class="fade" :style="on(2)">
      <text x="0" :y="RY(0) - 26" class="cap">time in the loop, ms</text>
      <text v-for="r in [0, 1, 2]" :key="r" x="0" :y="RY(r) + RH / 2 + 8" class="lab">rank {{ r }}</text>
      <line v-for="x in cuts" :key="x" :x1="x" :x2="x" :y1="CY + CH + 14" :y2="BOT" class="cut" />
    </g>
    <g v-for="l in loops" :key="l.k" class="fade" :style="on(2)">
      <g v-for="(v, r) in l.t" :key="r">
        <rect :x="LX[l.k] + 1" :y="RY(r)" :width="(v - (r === 1 ? WAIT[l.k] : 0)) * K" :height="RH" class="bx time" :class="{ slow: slowNow(l, r) }" />
        <rect v-if="r === 1" :x="LX[l.k] + 1 + (v - WAIT[l.k]) * K" :y="RY(1)" :width="WAIT[l.k] * K" :height="RH" class="bx wait" :class="{ gone: s >= 3 }" />
        <text :x="LX[l.k] + 12" :y="RY(r) + RH / 2 + 8" class="lab">{{ r === 1 && s >= 3 ? v - WAIT[l.k] : v }}</text>
      </g>
    </g>

    <!-- slowest before and after -->
    <g v-for="l in loops" :key="'s' + l.k" class="fade" :style="on(4)">
      <text :x="LX[l.k] + 12" :y="BOT + 44" class="cap">slowest: from {{ l.before }} to {{ l.after }}</text>
      <text :x="LX[l.k] + 12" :y="BOT + 82" class="key">saves {{ l.save }} ms</text>
    </g>
    <text class="sum fade" :style="on(5)" :x="LX[0] + 12" :y="BOT + 146">{{ loops.map((l) => l.save).join(' + ') }} = {{ total }} ms, plus savings outside the loops</text>

    <g class="fade" :style="on(2)" transform="translate(0 572)">
      <rect x="2" y="-8" width="28" height="26" class="bx wait" /><text x="44" y="14" class="cap">waiting for the CPU, taken by another program</text>
      <g class="fade" :style="on(4)"><rect x="640" y="-8" width="28" height="26" class="bx time slow" /><text x="682" y="14" class="cap">slowest rank after the change</text></g>
    </g>
  </svg>
</template>

<style scoped>
.ovlp { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.key { font-size: 26px; font-weight: 600; fill: var(--tb-teal); }
.sum { font-size: 30px; font-weight: 600; fill: var(--tb-teal); }
.bx { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 2; transition: fill var(--mo-fade) var(--mo-ease), opacity var(--mo-fade) var(--mo-ease); }
.rep, .time { fill: #adf0c7; }
.time.slow { fill: #6eea9e; }
.wait { fill: url(#ovlp-h); }
.wait.gone { fill: #ffffff; stroke: #aeacac; stroke-dasharray: 6 6; }
.cut { stroke: var(--tb-teal); stroke-width: 3; stroke-dasharray: 8 6; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
