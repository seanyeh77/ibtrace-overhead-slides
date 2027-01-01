<script setup>
import { useClicks } from '../utils/clicks.js'

const props = defineProps({
  fixLabel: { type: String, default: '分散到 8 個 node（固定規則）' },
  crowdLabel: { type: String, default: '擠到網卡旁（偵測器舊版的建議）' },
  cond: { type: String, default: '4 台、每台 16 rank；各和同一段的預設不綁核比' },
  only: { type: Array, default: null }, // program names to show; all when null
  so: { type: Boolean, default: true }, // show the two 「所以」 rows
  crowdAt: { type: Number, default: 3 }, // click at which the crowding dots move
  width: { type: Number, default: 1760 },
  timeWords: { type: Boolean, default: false }, // 「時間少／多」 instead of 「快／慢」
  why: { type: String, default: '試過 7 種擺放，只用「平均分散」這一條規則就最好或打平' },
  sameJob: { type: Boolean, default: false }, // crowding from job 2084235, the job of the fixed rule
  then: { type: String, default: '先判斷類別，只提那一類的修法' },
})

// advise slide 3: the two E1 findings as runtime relative to the default (no binding) = 1.
// gain = 1 - T(row) / T(default), from summary.json in seanyeh77/ibtrace:
//   spread to 8 nodes (fixed rule): logs/e1p2/e1p2-freeze-20261127/<program>/2084235 (second part)
//   crowd next to the NIC:          logs/e1/e1-freeze-20261126c/<program>/2083258 (first part, A2 vs A0)
// Step 0: every program at 1 (default). Step 1: the fixed rule moves left. Step 2: so, classify.
// Step 3: crowding moves right. Step 4: so, verify.
const clk = useClicks('AdvStakes:' + (props.only || []).join(','))
const c = () => clk.value

const allProgs = [
  { name: 'LU', fix: 0.034, crowd: -0.04986 },
  { name: 'BT', fix: 0.186, crowd: -0.24158 },
  { name: 'MG', fix: 0.600, crowd: -0.5523 },
  { name: 'allreduce', fix: 0.502, crowd: -0.65444 },
  { name: 'alltoall', fix: 0.121, crowd: -0.14318 },
]
// A2 vs A0 in job 2084235: docs/plan/E1_PART2_RESULTS.md section 2
const SAME = { LU: -0.040, BT: -0.238, MG: -0.418, allreduce: -0.618, alltoall: -0.159 }
if (props.sameJob) for (const p of allProgs) p.crowd = SAME[p.name]
const progs = props.only ? allProgs.filter((p) => props.only.includes(p.name)) : allProgs
const N = progs.length
const W = props.width
const D0 = 0.2, D1 = 1.8, X0 = N > 1 ? 230 : 150, X1 = W - 40
const x = (t) => X0 + ((t - D0) / (D1 - D0)) * (X1 - X0)
const XB = x(1)
const ROW = 72, Y0 = 92
const y = (i) => Y0 + i * ROW
const pct = (g) => (Math.abs(g) * 100).toFixed(1)

const lane = (i, k) => y(i) + (k === 'fix' ? -11 : 11)
const end = (p, k) => (k === 'fix' ? 1 - p.fix : 1 - p.crowd)
const shown = (k) => (k === 'fix' ? c() >= 1 : c() >= props.crowdAt)
const H = Y0 + (N - 1) * ROW + 90
const dotX = (p, k) => (shown(k) ? x(end(p, k)) : XB)
const bar = (p, k) => {
  const xe = dotX(p, k)
  return { x: `${Math.min(XB, xe)}px`, width: `${Math.abs(xe - XB)}px` }
}
const delay = (i) => ({ transitionDelay: `${i * 90}ms` })
const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
</script>

<template>
  <div class="stk" :style="{ width: `${W}px` }">
    <svg :viewBox="`0 0 ${W} ${H}`" :width="W" :height="H">
      <text :x="XB" y="22" text-anchor="middle" class="ax">{{ props.timeWords ? '執行時間，預設不綁核 = 1' : '預設不綁核 = 1' }}</text>
      <line :x1="XB" :x2="XB" y1="40" :y2="y(N - 1) + 40" class="base" />
      <g v-for="t in [0.5, 1.5]" :key="t">
        <line :x1="x(t)" :x2="x(t)" y1="40" :y2="y(N - 1) + 40" class="grid" />
      </g>
      <text v-for="t in [0.5, 1, 1.5]" :key="'l' + t" :x="x(t)" :y="y(N - 1) + 74" text-anchor="middle" class="ax">{{ t }}×</text>
      <text :x="X0" :y="y(N - 1) + 74" class="ax">較快</text>
      <text :x="X1" :y="y(N - 1) + 74" text-anchor="end" class="ax">較慢</text>

      <g v-for="(p, i) in progs" :key="p.name">
        <text v-if="N > 1" :x="X0 - 36" :y="y(i) + 10" text-anchor="end" class="name">{{ p.name }}</text>
        <text v-else x="0" y="26" class="name">{{ p.name }}</text>
        <g v-for="k in ['fix', 'crowd']" :key="k" :class="k">
          <rect class="bar mv" :y="lane(i, k) - 5" height="10" rx="5" :style="{ ...bar(p, k), ...delay(i) }" />
          <g class="mv" :style="{ transform: `translateX(${dotX(p, k)}px)`, ...delay(i), opacity: shown(k) ? 1 : 0 }">
            <circle class="dot" r="11" cx="0" :cy="lane(i, k)" />
            <text class="val" :x="k === 'fix' ? -24 : 24" :y="lane(i, k) + 9" :text-anchor="k === 'fix' ? 'end' : 'start'">
              {{ props.timeWords ? (k === 'fix' ? '時間少' : '時間多') : (k === 'fix' ? '快' : '慢') }} {{ pct(p[k]) }} %</text>
          </g>
        </g>
      </g>
      <circle v-for="(p, i) in progs" :key="'d' + i" class="dflt" r="9" :cx="XB" :cy="y(i)" :style="{ opacity: c() >= 1 ? 0 : 1 }" />
    </svg>

    <div class="leg" :style="{ marginLeft: `${X0}px` }">
      <span class="fix fade" :style="on(1)"><i />{{ props.fixLabel }}</span>
      <span class="crowd fade" :style="on(props.crowdAt)"><i />{{ props.crowdLabel }}</span>
      <span class="cond">{{ props.cond }}</span>
    </div>

    <template v-if="props.so">
    <div class="so-row fade" :style="on(2)">
      <div class="why">{{ props.why }}</div>
      <div class="so"><em>所以</em>{{ props.then }}</div>
    </div>
    <div class="so-row fade" :style="on(4)">
      <div class="why">舊版沒有實際執行就建議「集中在網卡旁」，結果變慢</div>
      <div class="so"><em>所以</em>實際跑過、確認比較快才建議</div>
    </div>
    </template>
  </div>
</template>

<style scoped>
.stk { font-family: "Noto Sans TC", sans-serif; }
svg { display: block; font-family: "Noto Sans TC", sans-serif; overflow: visible; }
.ax { font-size: 24px; fill: var(--tb-mut); }
.name { font-size: 30px; font-weight: 600; fill: var(--tb-ink); }
.base { stroke: var(--tb-ink); stroke-width: 2; }
.grid { stroke: var(--tb-rule); stroke-width: 1.5; }
.dflt { fill: #aeacac; transition: opacity 0.3s; }
.mv { transition: transform 0.9s cubic-bezier(0.2, 0.7, 0.2, 1), x 0.9s cubic-bezier(0.2, 0.7, 0.2, 1),
  width 0.9s cubic-bezier(0.2, 0.7, 0.2, 1), opacity 0.4s; }
.fix .bar { fill: var(--tb-teal); opacity: 0.35; }
.fix .dot { fill: var(--tb-teal); }
.fix .val { fill: var(--tb-teal); }
.crowd .bar { fill: #9a4d00; opacity: 0.35; }
.crowd .dot { fill: #9a4d00; }
.crowd .val { fill: #9a4d00; }
.val { font-size: 24px; font-weight: 600; font-variant-numeric: tabular-nums; }
.leg { display: flex; gap: 56px; margin: 4px 0 0 230px; font-size: 26px; color: var(--tb-mut); }
.leg i { display: inline-block; width: 18px; height: 18px; border-radius: 50%; margin-right: 12px; vertical-align: -1px; }
.leg .fix i { background: var(--tb-teal); }
.leg .crowd i { background: #9a4d00; }
.leg .cond { margin-left: auto; font-size: 22px; }
.fade { transition: opacity 0.5s, transform 0.5s; }
.so-row { margin-top: 26px; }
.so-row:first-of-type { margin-top: 36px; }
.why { font-size: 28px; line-height: 1.4; color: var(--tb-mut); }
.so { font-size: 40px; font-weight: 600; line-height: 1.4; color: var(--tb-ink); }
.so em { font-style: normal; font-size: 26px; letter-spacing: 0.08em; color: var(--tb-teal); margin-right: 20px; vertical-align: 4px; }
</style>
