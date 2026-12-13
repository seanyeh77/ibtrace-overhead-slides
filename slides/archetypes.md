---
theme: none
title: Archetypes
titleTemplate: '%s'
colorSchema: light
canvasWidth: 1920
aspectRatio: 16/9
lineNumbers: false
transition: view-transition
routerMode: hash
drawings:
  enabled: false
layout: cover
class: adv ov
subtitle: 四種可重用的投影片動畫元件：同一套尺寸、配色與動態
---

# Archetypes

---
layout: textbook
chapter: Archetype A · ArchCells
class: adv ov
clicks: 3
---

# 格子逐步改變：波前掃描

<ArchCells :rows="4" :cols="4" :size="124" :gap="16" :side="['16 ranks,', 'one tile each']" :steps="[
  { values: Array(16).fill('_'), states: '-'.repeat(16), caption: 'one tile per rank' },
  { values: Array.from({ length: 16 }, (_, k) => Math.floor(k / 4) + k % 4), states: 's'.repeat(16), order: 'diag', caption: 'lower sweep from the top-left corner' },
  { values: Array.from({ length: 16 }, (_, k) => 6 - Math.floor(k / 4) - k % 4), states: 'b'.repeat(16), order: 'rdiag', caption: 'upper sweep from the opposite corner' },
  { states: Array.from({ length: 16 }, (_, k) => (Math.floor(k / 4) + k % 4 === 3 ? 'h' : 'o')), caption: 'one diagonal at a time', foot: 'the other tiles wait' },
]" :legend="[
  { state: 's', text: 'lower sweep', steps: [1] },
  { state: 'b', text: 'upper sweep', steps: [2] },
  { state: 'h', text: 'working now', steps: [3] },
  { state: 'o', text: 'waiting', steps: [3] },
]" />

::note::
<Note :notes="[
  ['示意圖：LU 把平面切成 16 塊，每個 rank 一塊。'],
  ['數字是更新順序，從左上角一條對角線一條對角線往下。'],
  ['第二次掃描從對角反方向回來。'],
  ['同一時間只有一條對角線在算，其他 rank 等待。'],
]" />

---
layout: textbook
chapter: Archetype B · ArchCompare
class: adv ov
clicks: 2
---

# 比例軸上的比較：兩種擺放

<ArchCompare :min="0" :max="2.2" :ticks="[0.5, 1, 1.5]" base-label="default, not bound = 1"
  low-label="faster" high-label="slower"
  :series="[{ name: 'spread over 8 NUMA nodes', at: 1 }, { name: 'packed next to the NIC', at: 2, color: 'muted' }]"
  :rows="[
    { label: 'LU', values: [1 - 0.034, 1 + 0.04986], text: ['3.4 % faster', '5.0 % slower'] },
    { label: 'BT', values: [1 - 0.186, 1 + 0.24158], text: ['18.6 % faster', '24.2 % slower'] },
    { label: 'MG', values: [1 - 0.600, 1 + 0.5523], text: ['60.0 % faster', '55.2 % slower'] },
    { label: 'allreduce', values: [1 - 0.502, 1 + 0.65444], text: ['50.2 % faster', '65.4 % slower'] },
    { label: 'alltoall', values: [1 - 0.121, 1 + 0.14318], text: ['12.1 % faster', '14.3 % slower'] },
  ]" />

::note::
<Note :notes="[
  ['五個程式的執行時間，各和預設不綁核比，1 代表一樣快。'],
  ['平均分散到 8 個 NUMA node：五個程式都變快。'],
  ['集中在網卡旁：五個程式都變慢。'],
]" />

---
layout: textbook
chapter: Archetype C · ArchFlow
class: adv ov
clicks: 4
---

# 方塊與箭頭的流程：建議的產生

<ArchFlow :cell-h="72" :gap-y="34" :cell-w="360" :gap-x="140" :nodes="[
  { id: 'prog', title: 'MPI program', sub: 'unchanged', col: 0, row: 0, fill: 'base' },
  { id: 'trace', title: 'Traced run', sub: 'ibtrace record', col: 0, row: 1 },
  { id: 'cls', title: 'Classify', sub: 'one bottleneck class', col: 0, row: 2, at: 1 },
  { id: 'probe', title: 'Probe runs', sub: 'no tracer', col: 1, row: 2, at: 1, fill: 'base' },
  { id: 'cand', title: 'Candidates', sub: '2-3 settings', col: 0, row: 3, at: 2 },
  { id: 'ab', title: 'A/B + confirm', sub: 'same nodes, new runs', col: 0, row: 4, at: 3 },
  { id: 'no', title: 'Not confirmed', sub: 'keep current setting', col: 1, row: 4, at: 3, fill: 'base' },
  { id: 'sug', title: 'Suggestion', sub: 'confirmed only', col: 0, row: 5, at: 4, fill: 'bar' },
]" :edges="[
  { from: 'prog', to: 'trace' },
  { from: 'trace', to: 'cls' },
  { from: 'probe', to: 'cls' },
  { from: 'cls', to: 'cand' },
  { from: 'cand', to: 'ab' },
  { from: 'ab', to: 'no' },
  { from: 'ab', to: 'sug' },
]" :steps="['Trace', 'Classify', 'Candidates', 'Validate', 'Report']" />

::note::
<Note :notes="[
  ['程式不改，用 ibtrace 錄一次。'],
  ['先判斷瓶頸類別，探測執行提供額外證據。'],
  ['只在那一類裡挑 2–3 個設定。'],
  ['在同一批節點上 A/B 比較，再獨立確認。'],
  ['只有確認變快的設定才成為建議。'],
]" />

---
layout: textbook
chapter: Archetype D · ArchRanks
class: adv ov
clicks: 2
---

# rank 之間傳遞資料：環狀傳遞

<ArchRanks :steps="3" :pitch="130" :gap-x="120"
  :ghosts="[0, 1, 2, 3].map((i) => ({ r: i, c: 1 }))"
  :tokens="[0, 1, 2, 3].map((i) => ({ text: 'block ' + i, fill: ['svc', 'svc', 'bar'], d: i,
    pos: [{ r: i, c: 0 }, { r: i, c: 0 }, { r: (i + 1) % 4, c: 1 }] }))"
  :msgs="[0, 1, 2, 3].map((i) => ({ from: { r: i, c: 0 }, to: { r: (i + 1) % 4, c: 0 }, at: [1] }))"
  :notes="[['each rank holds one block'], ['each rank sends to the next'], ['each rank received', 'the block of the previous one']]" />

::note::
<Note :notes="[
  ['示意圖：4 個 rank，各有一塊資料。'],
  ['每個 rank 把資料送給下一個，rank 3 送回 rank 0。'],
  ['每個 rank 收到前一個 rank 的資料。'],
]" />

---
layout: textbook
chapter: Replacement · ArchRanks
class: adv ov
clicks: 3
---

# allreduce（osu_allreduce）：集體歸約通訊

<ArchRanks id="allreduce" :steps="4" :cell-w="360" :cell-h="100" :pitch="110" :gap-x="280"
  :ghosts="[0, 1, 2, 3].map((i) => ({ r: i, c: 0 }))"
  :tokens="[
    ...[0, 1, 2, 3].map((i) => ({ text: 'vector of rank ' + i, pos: [{ r: i, c: 0 }, { r: 1.5, c: 1 }], show: [true, false] })),
    { text: 'sum of all 4', pos: { r: 1.5, c: 1 }, show: [false, true], fill: 'bar' },
    ...[0, 1, 2, 3].map((i) => ({ text: 'sum of all 4', pos: [{ r: 1.5, c: 1 }, { r: 1.5, c: 1 }, { r: i, c: 0 }], show: [false, false, true], fill: 'bar' })),
  ]"
  :foot="['', '', '', '4 MB vectors, 200 times']" />

::note::
<Note :notes="[
  ['示意圖，4 個 rank。程式反覆呼叫 MPI_Allreduce 並計時。'],
  ['每個 rank 的向量加總，演算法由 MPI 函式庫決定。'],
  ['每個 rank 都拿到同一個總和。'],
  ['E1：每次 4 MB，重複 200 次。'],
]" />

---
layout: textbook
chapter: Replacement · 原版 OvAppColl
class: adv ov
clicks: 3
---

# allreduce（osu_allreduce）：集體歸約通訊

<OvAppColl kind="allreduce" />

::note::
<Note :notes="[
  ['原版手繪元件，和上一頁對照。'],
  ['每個 rank 的向量加總，演算法由 MPI 函式庫決定。'],
  ['每個 rank 都拿到同一個總和。'],
  ['E1：每次 4 MB，重複 200 次。'],
]" />
