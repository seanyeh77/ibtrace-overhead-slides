<script setup>
import { useClicks } from '../utils/clicks.js'

// Illustration (not measured data), three rows from top to bottom: what the thread really did,
// what the trace keeps, what advise counts. Rules from tag
// advise-freeze-20261203fix3 in seanyeh77/ibtrace: idle ucp_worker_progress calls are not recorded, their total goes
// into a5 of the next progress that progressed (src/libibtrace/hooks/ucp.c); only records that
// start in the segment are read (detect/runs.py); a record's idle counts only when the previous
// progress record was read too (advise/evidence.py comm_time).
const clk = useClicks('AdvIdle')
const N = 5
const c = () => Math.min(clk.value, N)

const X0 = 210, X1 = 1730
const x = (u) => X0 + (u * (X1 - X0)) / 100
const w = (a, b) => x(b) - x(a)
const LO = 20, HI = 86
const ACT_Y = 66, ROW_H = 44                 // actual
const TR_Y = 196                             // trace
const STK_Y = TR_Y - 26                      // where a counted idle piece starts its move
const PILE = 5, PILE_H = 4                   // folded idle: a pile on its progress record, one layer per call
const pileTop = (g) => TR_Y - 4 - g.ticks.length * PILE
const CNT_Y = 300, CNT_H = 40                // counted
const T = 0.6                                // one idle progress call

const calls = [{ a: 31, b: 37 }, { a: 53, b: 61 }, { a: 63, b: 67 }, { a: 84, b: 90 }]
const progs = [{ a: 10, b: 12 }, { a: 26, b: 28 }, { a: 48, b: 50 }, { a: 79, b: 81 }, { a: 96, b: 98 }]
const readP = (p) => p.a >= LO && p.a < HI
// idle progress calls in the gap before each recorded progress; prog = index of the record that gets them
const groups = [
  { prog: 1, ticks: [12.6, 13.9, 15.2, 16.5, 17.8, 19.1, 20.4, 21.7, 23.0, 24.3] },
  { prog: 2, ticks: [28.6, 29.8, 38.2, 40.2, 42.2, 44.2] },
  { prog: 3, ticks: [50.6, 51.8, 61.6, 67.6, 68.8, 70.0, 71.2, 72.4, 73.6, 74.8] },
  { prog: 4, ticks: [81.3, 82.5, 90.5, 91.7, 92.9] },
].map((g) => ({ ...g, len: g.ticks.length * T, counted: readP(progs[g.prog]) && readP(progs[g.prog - 1]) }))

// what advise counts, packed from the segment start in time order
const pieces = (() => {
  const raw = [
    ...progs.filter(readP).map((p) => ({ kind: 'prog', a: p.a, b: p.b, fy: TR_Y })),
    ...calls.map((k) => ({ kind: 'call', a: Math.max(k.a, LO), b: Math.min(k.b, HI), fy: TR_Y })),
    ...groups.filter((g) => g.counted).map((g) => {
      const p = progs[g.prog]
      return { kind: 'idle', a: p.a, b: p.a + g.len, fy: STK_Y, order: p.a - 0.01 }
    }),
  ].sort((p, q) => (p.order ?? p.a) - (q.order ?? q.a))
  let u = LO
  return raw.map((p) => { const slot = u; u += p.b - p.a; return { ...p, slot } })
})()
const countedU = pieces.reduce((s, p) => s + (p.b - p.a), 0)
const inSeg = (a, b) => Math.max(0, Math.min(b, HI) - Math.max(a, LO))
const actualU = [...calls, ...progs].reduce((s, k) => s + inSeg(k.a, k.b), 0)
  + groups.reduce((s, g) => s + g.ticks.reduce((t, a) => t + inSeg(a, a + T), 0), 0)
const pct = (u) => Math.round((u / (HI - LO)) * 100)

const on = (k) => ({ opacity: c() >= k ? 1 : 0 })
// trace copies start on the actual row and move down at step 1
const down = () => ({ transform: `translateY(${c() >= 1 ? TR_Y - ACT_Y : 0}px)` })
const tickPos = (g, i, a) => (c() >= 1
  ? { transform: `translate(${x(progs[g.prog].a)}px, ${TR_Y - 4 - (i + 1) * PILE}px)` }
  : { transform: `translate(${x(a)}px, ${ACT_Y}px)` })
const tickSize = (g) => (c() >= 1
  ? { width: `${w(progs[g.prog].a, progs[g.prog].b)}px`, height: `${PILE_H}px` }
  : { width: `${w(0, T) + 0.5}px`, height: `${ROW_H}px` })
const piecePos = (p) => (c() >= 3
  ? { transform: `translate(${x(p.slot)}px, ${CNT_Y}px)`, opacity: 1 }
  : { transform: `translate(${x(p.a)}px, ${p.fy}px)`, opacity: 0 })

const captions = [
  '程式真正的樣子：UCX 呼叫、有進展的 progress，和很多次沒進展的 progress（深色細條）。',
  'trace 不記沒進展的 progress，只把次數和總長記在下一筆有進展的 progress 上（疊起來的那一落）：位置不見了。',
  'advise 只讀開始時間在區段內的紀錄，超出區段結尾的部分裁掉。',
  '閒置只在前後兩筆 progress 都讀到時才算；跨過區段邊界的那段整段不算。',
  '和真正的通訊時間（下方括線）比，算出來的少了跨邊界的閒置：只會偏低，不會偏高。',
]
</script>

<template>
  <div class="idl">
    <svg class="dg" viewBox="0 0 1760 380" width="1760" height="380">
      <text :x="(x(0) + x(LO)) / 2" y="20" text-anchor="middle" class="zs m">跳過啟動</text>
      <text :x="(x(LO) + x(HI)) / 2" y="20" text-anchor="middle" class="zt">區段</text>
      <line :x1="x(0)" :x2="x(LO) - 4" y1="36" y2="36" class="br" />
      <line :x1="x(LO) + 4" :x2="x(HI)" y1="36" y2="36" class="br" />
      <line v-for="u in [0, LO, HI]" :key="u" :x1="x(u)" :x2="x(u)" y1="28" y2="44" class="br" />
      <line v-for="u in [LO, HI]" :key="'e' + u" :x1="x(u)" :x2="x(u)" y1="44" :y2="CNT_Y + CNT_H + 12" class="edge" />

      <!-- row 1: what really happened -->
      <text :x="X0 - 20" :y="ACT_Y + ROW_H / 2 + 9" text-anchor="end" class="zt">實際發生的</text>
      <rect :x="x(0)" :y="ACT_Y" :width="w(0, 100)" :height="ROW_H" class="lane" />
      <rect v-for="(k, i) in calls" :key="'ak' + i" :x="x(k.a)" :y="ACT_Y" :width="w(k.a, k.b)" :height="ROW_H" class="call" />
      <rect v-for="(p, i) in progs" :key="'ap' + i" :x="x(p.a)" :y="ACT_Y" :width="w(p.a, p.b)" :height="ROW_H" class="prog" />
      <template v-for="(g, gi) in groups" :key="'ag' + gi">
        <rect v-for="(a, i) in g.ticks" :key="i" :x="x(a)" :y="ACT_Y" :width="w(0, T)" :height="ROW_H" class="tick" />
      </template>

      <!-- row 2: what the trace keeps -->
      <g class="step" :style="on(1)">
        <text :x="X0 - 20" :y="TR_Y + ROW_H / 2 + 9" text-anchor="end" class="zt">trace 記下的</text>
        <rect :x="x(0)" :y="TR_Y" :width="w(0, 100)" :height="ROW_H" class="lane" />
      </g>
      <g class="mv" :style="down()">
        <rect v-for="(k, i) in calls" :key="'tk' + i" :x="x(k.a)" :y="ACT_Y" :width="w(k.a, k.b)" :height="ROW_H" class="call" />
        <rect v-for="(p, i) in progs" :key="'tp' + i" :x="x(p.a)" :y="ACT_Y" :width="w(p.a, p.b)" :height="ROW_H"
          class="prog" :class="{ gone: c() >= 2 && !readP(p) }" />
      </g>
      <template v-for="(g, gi) in groups" :key="'tg' + gi">
        <g v-for="(a, i) in g.ticks" :key="i" class="mv"
          :style="{ ...tickPos(g, i, a), transitionDelay: `${i * 40}ms`, opacity: c() >= 2 && !readP(progs[g.prog]) ? 0.25 : 1 }">
          <rect x="0" y="0" :style="tickSize(g)" class="tick tk" />
        </g>
      </template>

      <text :x="(x(31) + x(37)) / 2" :y="ACT_Y + ROW_H / 2 + 8" text-anchor="middle" class="zs">UCX</text>
      <text class="step zs" :style="{ ...on(1), transitionDelay: c() >= 1 ? '0.7s' : '0s' }" :x="(x(31) + x(37)) / 2" :y="TR_Y + ROW_H / 2 + 8" text-anchor="middle">UCX</text>

      <!-- step 2: the segment cuts the trace -->
      <g class="step" :style="on(2)">
        <rect :x="x(HI)" :y="TR_Y" :width="w(HI, 90)" :height="ROW_H" class="clip" />
        <text :x="x(11)" :y="TR_Y + ROW_H + 30" text-anchor="middle" class="zs m">沒讀進來</text>
        <text :x="x(97)" :y="TR_Y + ROW_H + 30" text-anchor="middle" class="zs m">沒讀進來</text>
      </g>

      <!-- step 3: the first folded idle is dropped: its previous progress was not read -->
      <g class="step" :style="on(3)">
        <line :x1="x(progs[1].a) - 12" :x2="x(progs[1].b) + 12" :y1="(pileTop(groups[0]) + TR_Y - 4) / 2" :y2="(pileTop(groups[0]) + TR_Y - 4) / 2" class="strike" />
        <text :x="x(progs[1].b) + 18" :y="(pileTop(groups[0]) + TR_Y - 4) / 2 + 8" class="zs acc">不算</text>
      </g>

      <!-- step 3: counted, packed from the segment start -->
      <g class="step" :style="on(3)">
        <text :x="X0 - 20" :y="CNT_Y + CNT_H / 2 + 9" text-anchor="end" class="zt">算進去的</text>
        <rect :x="x(LO)" :y="CNT_Y" :width="w(LO, HI)" :height="CNT_H" class="lane" />
      </g>
      <g v-for="(p, i) in pieces" :key="'c' + i" class="mv" :style="{ ...piecePos(p), transitionDelay: `${i * 60}ms` }">
        <rect x="0" y="0" :width="w(p.a, p.b)" :height="CNT_H" :class="p.kind === 'idle' ? 'tick' : p.kind" />
      </g>
      <text class="step zs" :style="on(3)" :x="x(HI) - 16" :y="CNT_Y + CNT_H / 2 + 8" text-anchor="end">算到 {{ pct(countedU) }} %</text>

      <!-- step 4: compare with the real communication time -->
      <g class="step" :style="on(4)">
        <line :x1="x(LO)" :x2="x(LO + actualU)" :y1="CNT_Y + CNT_H + 16" :y2="CNT_Y + CNT_H + 16" class="actual" />
        <line v-for="u in [LO, LO + actualU]" :key="'a' + u" :x1="x(u)" :x2="x(u)" :y1="CNT_Y + CNT_H + 6" :y2="CNT_Y + CNT_H + 26" class="actual" />
        <text :x="x(LO + actualU) + 14" :y="CNT_Y + CNT_H + 24" class="zs">真正 {{ pct(actualU) }} %</text>
      </g>

      <text x="1750" y="376" text-anchor="end" class="zs m">Step {{ c() + 1 }} of {{ N + 1 }}</text>
    </svg>
    <div class="leg">
      <span><i style="background:#e7e7e7" />其他（計算）</span>
      <span><i style="background:#adf0c7" />UCX、verbs 呼叫</span>
      <span><i style="background:#6eea9e" />有進展的 progress</span>
      <span><i style="background:var(--tb-teal)" />閒置的 progress</span>
      <span><i style="background:#aeacac" />裁掉的部分</span>
      <span><i class="dash" />沒讀進來</span>
    </div>

    <div class="cap">
      <p v-if="c() < N" class="say">{{ captions[c()] }}</p>
      <div v-else class="meter">
        <p class="say">所以算出來的比例是下界，真實值在它右邊的某處：</p>
        <div v-for="(m, i) in [{ v: 62, ok: true }, { v: 40, ok: false }]" :key="i" class="mrow">
          <div class="bar">
            <i class="got" :style="{ width: m.v + '%' }" />
            <i class="maybe" :style="{ left: m.v + '%', width: 100 - m.v + '%' }" />
            <b class="half" /><em v-if="i === 1" class="hl">50 %</em>
          </div>
          <span :class="{ ok: m.ok }">算到 {{ m.v }} %，{{ m.ok ? '真實值也過半' : '不一定沒過半' }}</span>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.idl { width: 1760px; font-family: "Noto Sans TC", sans-serif; }
.dg { display: block; overflow: visible; }
.dg text { font-family: "Noto Sans TC", sans-serif; }
.m { fill: var(--tb-mut); }
.acc { fill: var(--tb-teal); font-weight: 600; paint-order: stroke; stroke: #fff; stroke-width: 8px; stroke-linejoin: round; }
.br { stroke: #333333; stroke-width: 2; }
.edge { stroke: #333333; stroke-width: 2; stroke-dasharray: 6 6; }
.lane { fill: #e7e7e7; stroke: #1a1a1a; stroke-width: 2; }
.call { fill: #adf0c7; stroke: #1a1a1a; stroke-width: 2; }
.clip { fill: #aeacac; stroke: #1a1a1a; stroke-width: 2; }
.prog { fill: #6eea9e; stroke: #1a1a1a; stroke-width: 2; transition: fill 0.4s, stroke-dasharray 0.4s; }
.prog.gone { fill: #ffffff; stroke-dasharray: 5 4; }
.tick { fill: var(--tb-teal); }
.tk { transition: width 0.9s, height 0.9s; }
.actual { stroke: #1a1a1a; stroke-width: 3; }
.strike { stroke: #1a1a1a; stroke-width: 3; }
.step { transition: opacity 0.35s; }
.mv { transition: transform 0.9s cubic-bezier(0.2, 0.7, 0.2, 1), opacity 0.4s; }
.cap { min-height: 216px; margin-top: 18px; }
.say { font-size: 32px; line-height: 1.5; margin: 0; color: var(--tb-ink); }
.mrow { display: flex; align-items: center; gap: 32px; margin-top: 14px; }
.bar { position: relative; width: 900px; height: 30px; background: #e7e7e7; border: 1.5px solid #1a1a1a; flex: none; }
.bar i { position: absolute; top: 0; bottom: 0; }
.bar .got { left: 0; background: var(--tb-teal); }
.bar .maybe { background: repeating-linear-gradient(135deg, #adf0c7 0 8px, #e7e7e7 8px 16px); }
.bar .half { position: absolute; left: 50%; top: -10px; bottom: -10px; width: 3px; background: #1a1a1a; }
.bar .hl { position: absolute; left: 50%; top: 38px; transform: translateX(-50%); font-style: normal; font-size: 22px; color: var(--tb-mut); }
.mrow span { font-size: 32px; color: var(--tb-mut); }
.mrow span.ok { color: var(--tb-ink); font-weight: 600; }
.leg { display: flex; flex-wrap: wrap; gap: 6px 34px; margin: 10px 0 14px; font-size: 23px; color: var(--tb-ink); }
.leg span { display: inline-flex; align-items: center; gap: 10px; }
.leg i { display: inline-block; width: 34px; height: 22px; border: 2px solid #1a1a1a; box-sizing: border-box; }
.leg i.dash { border-style: dashed; background: #ffffff; }
</style>
