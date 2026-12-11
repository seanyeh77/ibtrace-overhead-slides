<script setup>
import { useClicks } from '../utils/clicks.js'
import { tex } from '../utils/tex.js'

// The whole classification of `ibtrace advise` as one tree on a large canvas; the camera starts on
// the whole tree, zooms into each class in turn, pans across, zooms to the summary, and zooms out.
// Rules from tag advise-freeze-20261203fix3 in seanyeh77/ibtrace (advise-thresholds/5):
// analysis/ibtrace/advise/classify.py (c_placement, c_bandwidth, c_network, c_cpu, classify) and
// analysis/ibtrace/advise/thresholds.py (3 %, 7.5 %, 50 %, MAX_CANDIDATES = 3, CLASS_ORDER).
// Each column: the checks on the path to "triggered", top to bottom ("是" goes down); beside each
// check, where the other answers lead.  The probes (bind in place, bandwidth) are runs the user makes and
// hands to advise; they are not a check on the program, so a missing probe is one more exit of the
// check that uses it, not a box of its own.  A part's full text shows only while the camera is on it (in
// the overview it would be too small to read, and a neighbour's text would be cut at the edge); the
// overview shows a short keyword per box in large text instead.
const clk = useClicks('AdvTree')
const N = 6
const c = () => Math.min(clk.value, N)

// ---- canvas ----
const VW = 1760, VH = 660                    // the viewport on the slide
const PAD = 40
const CW = 800, CG = 80                      // column width, gap between columns
const BW = 400, BH = 60                      // check boxes
const XL = 36                                // exit line from a box's right edge to its text
const LINE = 36                              // pitch of exit lines
const PITCH = 156                            // one check to the next, top to top
const ROOT_Y = PAD, ROOT_H = 72
const HEAD_Y = ROOT_Y + ROOT_H + 70, HEAD_H = 72
const CHK_Y = HEAD_Y + HEAD_H + 56           // first check of every column
const colX = (i) => PAD + i * (CW + CG)
const W = PAD * 2 + 4 * CW + 3 * CG

const cols = [
  { name: '記憶體位置', checks: [
    { k: '換過 node', t: 'trace：沒綁核且換過 node', out: ['否：不觸發', '沒有 CPU 讀數：無法判定'] },
    { k: '綁核收益 $> 3\\,\\%$', t: '綁核 A/B：下界 $> 3\\,\\%$', out: ['上界 $< 3\\,\\%$：不觸發', '跨過 3 %：無法判定', '沒跑這組 A/B：無法判定'] },
    { k: '遠端頁 $\\ge 7.5\\,\\%$', t: '遠端頁 $\\ge 7.5\\,\\%$', out: ['否：不觸發，綁核仍列為候選', '量不到：無法判定'] },
  ] },
  { name: '記憶體頻寬', checks: [
    { k: '四種組合 $> 3\\,\\%$', t: '四種組合下界都 $> 3\\,\\%$', out: ['四種上界都 $< 3\\,\\%$：不觸發', '其他：無法判定', '沒跑頻寬探測：無法判定'] },
  ] },
  { name: '網路', checks: [
    { k: '量得到', t: '通訊比例量得到', out: ['否：無法判定'] },
    { k: '通訊 $\\ge 50\\,\\%$', t: '關鍵 rank $\\ge 50\\,\\%$', out: ['否：不觸發'] },
    { k: '網卡或擴展', t: '網卡 $\\ge 50\\,\\%$ 或擴展 $> 3\\,\\%$', out: ['都量不到：無法判定', '量到都沒過：不觸發'] },
  ] },
  { name: 'CPU', checks: [
    { k: '量得到', t: '通訊比例量得到', out: ['否：無法判定'] },
    { k: '計算 $> 50\\,\\%$', t: '$1 - \\text{通訊比例} > 50\\,\\%$', out: ['否：不觸發'] },
    { k: '記憶體沒觸發', t: '兩個記憶體類都不觸發', out: ['有觸發：不觸發', '有無法判定：無法判定'] },
  ], note: '只回報，不提候選' },
]
const chkY = (k) => CHK_Y + k * PITCH
const hitY = (col) => chkY(col.checks.length)
const HIT_W = 160
const COL_BOTTOM = chkY(Math.max(...cols.map((col) => col.checks.length))) + BH   // the deepest column's "triggered"
const BUS_Y = COL_BOTTOM + 60
const SUM_Y = BUS_Y + 60, SUM_W = 380
const SUM_X = (W - SUM_W) / 2 - 360
const summary = [
  '看觸發的類別有幾個：',
  '0 個：無法判定，不提候選',
  '1 個：它就是主要類別',
  '多個：探測收益大的記憶體類在前，再來是網路、CPU',
  '只用第一個類別的候選，最多 3 組',
]
const H = SUM_Y + Math.max(BH, summary.length * LINE) + PAD

// ---- camera: a canvas rectangle fitted into the viewport ----
const fit = (x, y, w, h, cap = 1) => {
  const s = Math.min(VW / w, VH / h, cap)
  return { s, tx: VW / 2 - s * (x + w / 2), ty: VH / 2 - s * (y + h / 2) }
}
const colView = (i) => fit(colX(i) - 20, HEAD_Y - 20, CW + 40, COL_BOTTOM - HEAD_Y + 60)
const views = [
  fit(0, 0, W, H),
  colView(0), colView(1), colView(2), colView(3),
  sumView(),
  fit(0, 0, W, H),
]
// the summary: from just above the deepest "triggered" box down, centred on the summary block
function sumView() {
  const s = 1.2
  const cx = (SUM_X + SUM_X + SUM_W + XL + 10 + 760) / 2
  return { s, tx: VW / 2 - s * cx, ty: -s * (BUS_Y - 90) }
}
const cam = () => {
  const v = views[c()]
  return { transform: `translate(${v.tx}px, ${v.ty}px) scale(${v.s})` }
}
// a part's text shows only while the camera is on it (step k shows part k: columns 1-4, summary 5)
const detail = (k) => ({ opacity: c() === k ? 1 : 0 })
// in the overview (first and last step) each box shows a short keyword in large text instead
const overview = () => c() === 0 || c() === N
const brief = () => ({ opacity: overview() ? 1 : 0 })

// elbow lines: root to the four heads, each "triggered" to the summary
const rootX = W / 2
const headMid = (i) => colX(i) + BW / 2
const ROOT_BUS = ROOT_Y + ROOT_H + 35
const sumMid = SUM_X + SUM_W / 2

const steps = ['Overview', 'Memory placement', 'Memory bandwidth', 'Network', 'CPU', 'Summary', 'Overview']
const captions = [
  '整棵樹：三個類別各自判斷，CPU 等兩個記憶體類別的結果，最後匯總。',
  '記憶體位置：trace 看 rank 有沒有被搬過；綁核 A/B 由使用者另外跑好交給 advise。',
  '記憶體頻寬：只看使用者另外跑的探測。四種組合都在 3 % 同一邊才有結論。',
  '網路：關鍵 rank 通訊過半是必要條件，再加上網卡忙或擴展探測其中一個。',
  'CPU：剩下的類別。通訊以外過半，而且兩個記憶體類別都確定沒觸發，才判 CPU。',
  '觸發的類別依序排，只用第一個的候選。負載不均另外回報，不參與分類。',
  '每一類的結果只有三種：觸發、不觸發、無法判定。',
]
</script>

<template>
  <div class="tree">
    <svg class="dg" :viewBox="`0 0 ${VW} ${VH}`" :width="VW" :height="VH">
      <defs>
        <marker id="advtree-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto">
          <path d="M0,0 L10,5 L0,10 z" fill="#333333" />
        </marker>
      </defs>
      <g class="cam" :style="cam()">
        <!-- root and the lines to the four classes -->
        <rect :x="rootX - 200" :y="ROOT_Y" width="400" :height="ROOT_H" class="root" />
        <text :x="rootX" :y="ROOT_Y + ROOT_H / 2 + 17" text-anchor="middle" class="big">advise 分類</text>
        <line :x1="rootX" :x2="rootX" :y1="ROOT_Y + ROOT_H" :y2="ROOT_BUS" class="ln" />
        <line :x1="headMid(0)" :x2="headMid(3)" :y1="ROOT_BUS" :y2="ROOT_BUS" class="ln" />
        <line v-for="i in 4" :key="'rh' + i" :x1="headMid(i - 1)" :x2="headMid(i - 1)" :y1="ROOT_BUS" :y2="HEAD_Y - 2"
          class="ln" marker-end="url(#advtree-arrow)" />

        <g v-for="(col, ci) in cols" :key="ci">
          <rect :x="colX(ci)" :y="HEAD_Y" :width="BW" :height="HEAD_H" class="hbox" />
          <text :x="headMid(ci)" :y="HEAD_Y + HEAD_H / 2 + 17" text-anchor="middle" class="head">{{ col.name }}</text>
          <line :x1="headMid(ci)" :x2="headMid(ci)" :y1="HEAD_Y + HEAD_H" :y2="chkY(0) - 2" class="ln" marker-end="url(#advtree-arrow)" />

          <g v-for="(k, ki) in col.checks" :key="ki">
            <rect :x="colX(ci)" :y="chkY(ki)" :width="BW" :height="BH" class="chk" />
            <foreignObject :x="colX(ci)" :y="chkY(ki)" :width="BW" :height="BH" class="fade" :style="detail(ci + 1)"><div class="fo bt"><span v-html="tex(k.t)" /></div></foreignObject>
            <foreignObject :x="colX(ci) - 40" :y="chkY(ki) - 10" :width="BW + 80" :height="BH + 20" class="fade" :style="brief()"><div class="fo kw"><span v-html="tex(k.k)" /></div></foreignObject>
            <line :x1="headMid(ci)" :x2="headMid(ci)" :y1="chkY(ki) + BH" :y2="chkY(ki + 1) - 2" class="ln" marker-end="url(#advtree-arrow)" />
            <text :x="headMid(ci) + 12" :y="(chkY(ki) + BH + chkY(ki + 1)) / 2 + 10" class="ex fade" :style="detail(ci + 1)">是</text>
            <line :x1="colX(ci) + BW" :x2="colX(ci) + BW + XL" :y1="chkY(ki) + BH / 2" :y2="chkY(ki) + BH / 2" class="ln" />
            <foreignObject v-for="(o, oi) in k.out" :key="oi" :x="colX(ci) + BW + XL + 10" :y="chkY(ki) + BH / 2 - LINE / 2 + oi * LINE"
              :width="CW - BW - XL - 10" :height="LINE" class="fade" :style="detail(ci + 1)"><div class="fo left ex"><span v-html="tex(o)" /></div></foreignObject>
          </g>
          <rect :x="headMid(ci) - HIT_W / 2" :y="hitY(col)" :width="HIT_W" :height="BH" class="hit" />
          <text :x="headMid(ci)" :y="hitY(col) + BH / 2 + 11" text-anchor="middle" class="bt fade" :style="detail(ci + 1)">觸發</text>
          <text :x="headMid(ci)" :y="hitY(col) + BH / 2 + 16" text-anchor="middle" class="kw fade" :style="brief()">觸發</text>
          <text v-if="col.note" :x="headMid(ci) + HIT_W / 2 + 16" :y="hitY(col) + BH / 2 + 10" class="ex fade" :style="detail(ci + 1)">{{ col.note }}</text>
          <line :x1="headMid(ci)" :x2="headMid(ci)" :y1="hitY(col) + BH" :y2="BUS_Y" class="ln" />
        </g>

        <!-- summary -->
        <line :x1="headMid(0)" :x2="headMid(3)" :y1="BUS_Y" :y2="BUS_Y" class="ln" />
        <line :x1="sumMid" :x2="sumMid" :y1="BUS_Y" :y2="SUM_Y - 2" class="ln" marker-end="url(#advtree-arrow)" />
        <rect :x="SUM_X" :y="SUM_Y" :width="SUM_W" :height="HEAD_H" class="hbox" />
        <text :x="sumMid" :y="SUM_Y + HEAD_H / 2 + 17" text-anchor="middle" class="head">匯總</text>
        <line :x1="SUM_X + SUM_W" :x2="SUM_X + SUM_W + XL" :y1="SUM_Y + HEAD_H / 2" :y2="SUM_Y + HEAD_H / 2" class="ln" />
        <text v-for="(o, oi) in summary" :key="'s' + oi" :x="SUM_X + SUM_W + XL + 10" :y="SUM_Y + HEAD_H / 2 + 10 + oi * LINE"
          class="ex fade" :style="detail(5)">{{ o }}</text>
      </g>
    </svg>
    <div class="foot">
      <p class="say">{{ captions[c()] }}</p>
      <span class="stp">Step {{ c() + 1 }} of {{ N + 1 }}  {{ steps[c()] }}</span>
    </div>
  </div>
</template>

<style scoped>
.tree { width: 1760px; font-family: "Noto Sans TC", sans-serif; }
.dg { display: block; overflow: hidden; }
.dg text { font-family: "Noto Sans TC", sans-serif; fill: var(--tb-ink); }
.cam { transform-origin: 0 0; transition: transform 1.1s cubic-bezier(0.2, 0.7, 0.2, 1); }
.big { font-size: 48px; font-weight: 700; }
.head { font-size: 48px; font-weight: 700; }
.bt { font-size: 30px; }
.kw { font-size: 44px; font-weight: 600; }
.ex { font-size: 28px; }
.fade { transition: opacity 0.5s; }
.fo { height: 100%; display: flex; align-items: center; justify-content: center; color: var(--tb-ink); white-space: nowrap; line-height: 1; }
.fo.left { justify-content: flex-start; }
.root { fill: #ffffff; stroke: #1a1a1a; stroke-width: 2; }
.hbox { fill: #aeacac; stroke: #1a1a1a; stroke-width: 2; }
.chk { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 2; }
.hit { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 2; }
.ln { stroke: #333333; stroke-width: 2; fill: none; }
.foot { display: flex; justify-content: space-between; align-items: baseline; gap: 40px; margin-top: 12px; }
.say { font-size: 30px; line-height: 1.45; margin: 0; color: var(--tb-ink); }
.stp { font-size: 23px; color: var(--tb-mut); white-space: nowrap; }
</style>
