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
subtitle: 五種可重用的動畫元件，加上每種版型各一張不帶任何 class 的基底頁
---

# Archetypes

---
layout: textbook
chapter: Archetype A · ArchCells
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

---
layout: textbook
chapter: Archetype E · ArchTable
clicks: 2
---

# 條件與結果的表格：一列一列出現

<ArchTable :head="['項目', '實測']" :at="[1, 1, 2]" hot :rows="[
  ['每個 MPI 呼叫：包裝、寫記錄', '23 ns、48 ns'],
  ['每個 MPI 呼叫：讀計數器', '99 ns'],
  ['整個執行：開 tracer 多出的時間', '0–21 %，幾乎固定'],
]" />

::note::
<Note :notes="[['表頭先出現。'], ['前兩列一起出現。'], ['最後一列。']]" />

---
layout: section
number: 1
chapter: Base · section
question: 不帶任何 deck class，每種版型是否都合規？
---

# 基底版型

- **1.1** 標題、表格與筆記欄
- **1.2** 列、比較、定義
- **1.3** 圖、摘要、結論、結尾

---
layout: objectives
chapter: Base · objectives
---

# 這一節檢查什麼

1. 每種版型不加 class 就通過檢查。
2. 表格、筆記欄、標籤的字級都來自共用樣式。
3. 還沒出現的內容用灰字，不用透明度。

---
layout: textbook
chapter: Base · textbook
ltag: Terminal
---

# 表格與筆記欄

| 設定 | 總時間 | 判定 |
|---|---|---|
| 預設 | 549 ms | 基準 |
| 保留暫存空間 | 304 ms | 加入 |
| 多開 rail | 757 ms | 排除 |

::note::
<Note :notes="[['表頭與內文同級，不上色。']]" />

---
layout: textbook
chapter: Base · textbook
---

# 名詞清單

<div class="deflist wide-term">
  <div><b>rail</b><span>一張網卡加上它的網路線。</span></div>
  <div><b>rank</b><span>MPI 程式中的每一個行程。</span></div>
</div>

---
layout: rows
chapter: Base · rows
reveal: true
clicks: 2
items:
  - label: 做法 1
    title: counter 做法
    text: ['只看網卡的 counter 與設定。']
  - label: 做法 2
    title: profiler 做法
    text: ['時間最多的那一類就是瓶頸。']
  - label: 本研究
    title: 反事實模型
    text: ['逐次呼叫看最慢的 rank。']
---

# 列：還沒出現的列是灰字

---
layout: compare
chapter: Base · compare
left: 預設
right: 保留暫存空間
reveal: true
clicks: 2
rows:
  - ['總時間', '549 ms', '304 ms']
  - ['登記占比', '45.4 %', '17.9 %']
---

# 比較：表頭不上色

---
layout: definition
chapter: Base · definition
term: allreduce
kind: MPI 的集體通訊
---

<AtAllreduce />

每個 rank 都拿到全部的加總。

---
layout: figure
chapter: Base · figure
takeaway: 圖撐滿內容區。
---

# 圖

<AtDelta />

---
layout: statement
chapter: Base · statement
---

# 結論句直接放在頁面上

不加卡片、陰影或色條。

---
layout: bento
chapter: Base · bento
big: true
---

# 摘要

<Tile variant="hero" label="主要發現" value="使用率給出有害建議">counter 的建議：慢 38 %。</Tile>
<Tile variant="accent" label="選對動作" value="93 %">在沒看過的程式上。</Tile>
<Tile label="資料集" value="2,200 次執行">每一筆都實際執行。</Tile>
<Tile label="限制" value="收益大小仍不夠準" wide>誤差與 counter 做法相當。</Tile>

---
layout: end
chapter: Base · end
next: 下一份簡報
---

# Q&A

- `ΔT`
