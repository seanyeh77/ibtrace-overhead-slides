<script setup>
import { useClicks } from '../utils/clicks.js'
import { tex } from '../utils/tex.js'

// The bandwidth probe's interval, step by step (slide 11's formulas). Illustrative numbers, not
// measured: 10 compute times per setting (compute = wall x (1 - comm share)); d = mean ln compute
// (32 per host) - mean ln compute (16 per host); se = sqrt(s1^2/n1 + s2^2/n2), Welch df 11.0, t 2.20;
// gain = 1 - e^-d = 5.1 % [3.9 %, 6.4 %]. Each of the four combinations must have its lower bound above 3 %.
// Points copy to the group mean, the sd band opens, the d point drops onto the gain axis, the interval opens.
const clk = useClicks('WelchSvg')
const N = 5
const c = () => Math.min(clk.value, N)

const D = {
  dense: [101.2, 99.1, 103.5, 100.4, 98.7, 102.8, 100.9, 104.1, 99.6, 101.7],
  sparse: [95.8, 96.4, 95.1, 96.9, 95.5, 96.2, 95.9, 96.7, 95.3, 96.0],
  mDense: 4.616950, mSparse: 4.564123, sdDense: 0.018149, sdSparse: 0.006110,
  se: 0.006056, df: 11.0, t: 2.20, d: 0.05283, h: 0.01333, gain: 0.0515, lo: 0.0387, hi: 0.0640,
}
const X0 = 300, X1 = 1680
const tx = (s) => X0 + ((s - 94) / (106 - 94)) * (X1 - X0)          // seconds axis 94-106
const gx = (g) => X0 + (g / 0.08) * (X1 - X0)                       // gain axis 0-8 %
const ROWS = [
  { name: '32 per host', y: 110, pts: D.dense, m: D.mDense, sd: D.sdDense },
  { name: '16 per host', y: 220, pts: D.sparse, m: D.mSparse, sd: D.sdSparse },
]
const AX_T = 290
const GY = 500, AX_G = 560
const ticksT = [94, 96, 98, 100, 102, 104, 106]
const ticksG = [0, 0.02, 0.04, 0.06, 0.08]
const steps = ['Two groups', 'Mean of ln T', 'Spread', 'Standard error', 'Interval', 'Against 3 %']
const captions = [
  '數字為舉例：兩個設定各跑 10 次，每一點是一次的計算時間 $= \\text{牆鐘} \\times (1 - \\text{通訊比例})$。',
  '比 $\\ln$ 計算時間的平均，差 $d = 0.053$；圖上的秒數是 $e^{\\text{平均} \\ln}$，即幾何平均。',
  '兩組的散布不同，每台較多的約是較少的 3 倍；Welch 不假設兩組一樣。',
  '$\\mathrm{se}$ 標準誤，$s_1$、$s_2$ 是每台較多、較少兩組 $\\ln$ 計算時間的標準差；$\\mathrm{df}$ 自由度用 Welch 的公式。',
  '區間 $= d \\pm t \\times \\mathrm{se}$，換成收益 $1 - e^{-d}$：5.1 %，區間 3.9 % 到 6.4 %。',
  '這一種組合的下界 3.9 % 高於 3 %；四種組合都高於 3 % 才算觸發。',
]
const f1 = (v) => v.toFixed(1)
const D_TEX = tex('$d = 0.053$')
const SE_TEX = tex('$\\mathrm{se} = \\sqrt{s_1^2 / 10 + s_2^2 / 10} = 0.0061,\\quad \\mathrm{df} \\approx 11,\\quad t = 2.20$')
const mx = (r) => tx(Math.exp(r.m))
const D_MID = () => (tx(Math.exp(D.mSparse)) + tx(Math.exp(D.mDense))) / 2
const D_Y = 165
const EASE = 'cubic-bezier(0.2, 0.7, 0.2, 1)'
// a copy of each run slides to its group's mean on step 1, then fades
const ghost = (r, p, pi) => (c() >= 1
  ? { transform: `translate(${mx(r)}px, ${r.y}px)`, opacity: 0,
      transition: `transform 0.7s ${EASE} ${pi * 30}ms, opacity 0.2s ${550 + pi * 30}ms` }
  : { transform: `translate(${tx(p)}px, ${r.y}px)`, opacity: 1, transition: 'none' })
// lines draw on: pathLength 1, dash offset 1 -> 0
const drawn = (k, delay = 0) => ({ strokeDashoffset: c() >= k ? 0 : 1,
  transition: `stroke-dashoffset 0.4s ${EASE} ${c() >= k ? delay : 0}ms` })
const grow = (k, delay = 0) => ({ transform: `scaleX(${c() >= k ? 1 : 0})`, opacity: c() >= k ? 1 : 0,
  transition: `transform 0.6s ${EASE} ${c() >= k ? delay : 0}ms, opacity 0.2s ${c() >= k ? delay : 0}ms` })
// the d point travels from the d bracket down to the gain axis on step 4
const pt = () => (c() >= 4
  ? { transform: `translate(${gx(D.gain)}px, ${GY}px)`, opacity: 1 }
  : { transform: `translate(${D_MID()}px, ${D_Y}px)`, opacity: 0 })
const lateOn = (k, delay) => ({ opacity: c() >= k ? 1 : 0, transition: `opacity 0.3s ${c() >= k ? delay : 0}ms` })
</script>

<template>
  <div class="w">
    <svg class="dg" viewBox="0 0 1760 600" width="1760" height="600">
      <line :x1="X0" :x2="X1" :y1="AX_T" :y2="AX_T" class="ax" />
      <g v-for="s in ticksT" :key="s">
        <line :x1="tx(s)" :x2="tx(s)" :y1="AX_T" :y2="AX_T + 10" class="ax" />
        <text :x="tx(s)" :y="AX_T + 38" text-anchor="middle" class="zs">{{ s }} s</text>
      </g>
      <g v-for="(r, ri) in ROWS" :key="ri">
        <text :x="X0 - 40" :y="r.y + 9" text-anchor="end" class="zt">{{ r.name }}</text>
        <line :x1="X0" :x2="X1" :y1="r.y" :y2="r.y" class="lane" />
        <!-- spread: mean +- 1 sd on log time, grows out from the mean -->
        <rect class="band" :style="grow(2)" :x="tx(Math.exp(r.m - r.sd))" :y="r.y - 26"
          :width="tx(Math.exp(r.m + r.sd)) - tx(Math.exp(r.m - r.sd))" height="52" />
        <circle v-for="(p, pi) in r.pts" :key="pi" :cx="tx(p)" :cy="r.y" r="10" class="dot" />
        <circle v-for="(p, pi) in r.pts" :key="'g' + pi" cx="0" cy="0" r="10" class="dot ghost" :style="ghost(r, p, pi)" />
        <line :x1="mx(r)" :x2="mx(r)" :y1="r.y - 40" :y2="r.y + 40" class="mean" pathLength="1" :style="drawn(1, 650)" />
        <text :x="mx(r) - (ri ? 14 : 0)" :y="ri ? r.y - 36 : r.y - 50" :text-anchor="ri ? 'end' : 'middle'"
          class="zs" :style="lateOn(1, 700)">{{ f1(Math.exp(r.m)) }} s</text>
      </g>
      <line :x1="tx(Math.exp(D.mSparse))" :x2="tx(Math.exp(D.mDense))" :y1="D_Y" :y2="D_Y" class="dl" pathLength="1" :style="drawn(1, 950)" />
      <foreignObject :x="D_MID() - 150" :y="D_Y + 2" width="300" height="40" :style="lateOn(1, 1150)">
        <div class="fo fs"><span v-html="D_TEX" /></div>
      </foreignObject>
      <foreignObject x="280" y="340" width="1200" height="80" :style="lateOn(3, 0)">
        <div class="fo"><span v-html="SE_TEX" /></div>
      </foreignObject>
      <g :style="lateOn(4, 0)">
        <line :x1="X0" :x2="X1" :y1="AX_G" :y2="AX_G" class="ax" />
        <g v-for="g in ticksG" :key="g">
          <line :x1="gx(g)" :x2="gx(g)" :y1="AX_G" :y2="AX_G + 10" class="ax" />
          <text :x="gx(g)" :y="AX_G + 38" text-anchor="middle" class="zs">{{ Math.round(g * 100) }} %</text>
        </g>
        <text :x="X0 - 40" :y="GY + 9" text-anchor="end" class="zt">gain</text>
      </g>
      <!-- interval opens out from the point after it lands -->
      <rect class="bar" :style="grow(4, 1000)" :x="gx(D.lo)" :y="GY - 14" :width="gx(D.hi) - gx(D.lo)" height="28" />
      <text :x="gx(D.lo)" :y="GY - 26" text-anchor="middle" class="zs" :style="lateOn(4, 1300)">3.9 %</text>
      <text :x="gx(D.hi)" :y="GY - 26" text-anchor="middle" class="zs" :style="lateOn(4, 1300)">6.4 %</text>
      <circle cx="0" cy="0" r="11" class="dot pt" :style="pt()" />
      <line :x1="gx(0.03)" :x2="gx(0.03)" :y1="GY - 60" :y2="AX_G" class="thr" :style="{ transform: `scaleY(${c() >= 5 ? 1 : 0})` }" />
      <text :x="gx(0.03) - 12" :y="GY - 34" text-anchor="end" class="zs acc" :style="lateOn(5, 250)">3 %</text>
    </svg>
    <div class="foot">
      <p class="say" v-html="tex(captions[c()])" />
      <span class="stp">Step {{ c() + 1 }} of {{ N + 1 }}  {{ steps[c()] }}</span>
    </div>
  </div>
</template>

<style scoped>
.w { width: 1760px; }
.dg { display: block; overflow: visible; }
.fo { height: 100%; display: flex; align-items: center; justify-content: center; font-size: 34px; color: var(--tb-ink); }
.fs { font-size: 25px; }
.dg text { font-family: "Noto Sans TC", sans-serif; fill: var(--tb-ink); }
.ax { stroke: #333333; stroke-width: 2; }
.lane { stroke: #e2dfdc; stroke-width: 1.5; }
.dot { fill: #adf0c7; stroke: #1a1a1a; stroke-width: 2; }
.pt { fill: #94f2b8; transition: transform 1s cubic-bezier(0.45, 0, 0.55, 1) 0.2s, opacity 0.2s; }
.band { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 2; transform-box: fill-box; transform-origin: center; }
.bar { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 2; transform-box: fill-box; transform-origin: center; }
.mean { stroke: #1a1a1a; stroke-width: 4; stroke-dasharray: 1; }
.dl { stroke: #1a1a1a; stroke-width: 3; stroke-dasharray: 1; }
.thr { stroke: var(--tb-teal); stroke-width: 4; stroke-dasharray: 10 8; transform-box: fill-box; transform-origin: top; transition: transform 0.4s cubic-bezier(0.2, 0.7, 0.2, 1); }
.acc { fill: var(--tb-teal); font-weight: 600; }
.foot { display: flex; justify-content: space-between; align-items: baseline; gap: 40px; margin-top: 20px; }
.say :deep(.katex) { font-size: 1.1em; }   /* sub- and superscripts stay at 22 px or more */
.say { font-size: 30px; line-height: 1.45; margin: 0; color: var(--tb-ink); font-family: "Noto Sans TC", sans-serif; }
.stp { font-size: 23px; color: var(--tb-mut); white-space: nowrap; }
</style>
