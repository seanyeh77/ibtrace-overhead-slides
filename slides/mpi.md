---
theme: none
title: ibtrace · MPI 層與逐段計數器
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
class: adv mpi
subtitle: 每個 rank 的時間在 MPI 外還是 MPI 內，在不在 CPU 上，在等哪一層記憶體
---

# ibtrace 的 MPI 層與逐段計數器

---
layout: figure
chapter: Motivation · 缺口
class: adv mpi
clicks: 1
takeaway: recorded 有記錄、not recorded 沒有記錄、layer 層
---

# MPI 呼叫的起點與終點原本看不到

<MpiLayers />

---
layout: figure
chapter: Mechanism · 攔截
class: adv mpi
clicks: 2
takeaway: C program C 程式、Fortran program Fortran 程式、Fortran wrapper Fortran 的包裝
---

# 攔截 - C 與 Fortran 是兩條路

<MpiPaths />

---
layout: textbook
chapter: Mechanism · 記錄
class: adv mpi
---

# 每筆 MPI 記錄的六個值

<table class="dense">
<thead><tr><th>呼叫</th><th>a0 到 a5</th></tr></thead>
<tbody>
<tr><td>Send、Recv</td><td>通訊器、對方 rank、bytes、tag、0、Recv 的實際來源</td></tr>
<tr><td>Sendrecv</td><td>通訊器、目的地、送出 bytes、送出 tag、來源、預定收到 bytes</td></tr>
<tr><td>Isend、Irecv</td><td>通訊器、對方 rank、bytes、tag、呼叫後的 request、0</td></tr>
<tr><td>Wait、Test</td><td>呼叫前的 request、Test 的完成旗標、0、0、1、0</td></tr>
<tr><td>Waitall 等</td><td>0、完成數、0、0、request 數、Waitany 的 index</td></tr>
<tr><td>collective</td><td>通訊器、root（沒有記 −1）、送出 bytes、收到 bytes、op、0</td></tr>
<tr><td>Init</td><td>world rank、world size、取得的執行緒層級</td></tr>
<tr><td>Comm_split 等</td><td>上層通訊器、新通訊器、新的 rank、新的 size、color、0</td></tr>
</tbody>
</table>

::note::
每筆另有開始時間與長度，和 UCX、verbs 的記錄同一個時鐘。

bytes ＝ count × `PMPI_Type_size`。呼叫失敗時不查。

沒完成的 `MPI_Test` 連續幾次折成一筆 `mpi_test_idle`。

---
layout: textbook
chapter: Counters · 讀法
class: adv mpi
clicks: 4
---

# 逐段計數器 - 在進出 MPI 的地方讀

<SegTimeline />

::note::
<Note :notes="[
  '一個 rank 的一段時間：MPI 外與 MPI 內交替。',
  '每次最外層的 MPI 進入與離開，各讀一次整組計數器。',
  '兩次讀數相減，加到 MPI 外或 MPI 內的總和。',
  '有記錄的 MPI 呼叫結束時，兩個總和各寫成一筆，再歸零。',
  '第一次進 MPI 時開計數器，開的時間記在 cfg。',
]" />

---
layout: textbook
chapter: Counters · 事件
class: adv mpi
---

# 每次讀的六個值與三種狀態

<table class="dense">
<thead><tr><th>值</th><th>事件</th><th>意思</th></tr></thead>
<tbody>
<tr><td>a0</td><td><code>task-clock</code></td><td>執行緒在 CPU 上的 ns</td></tr>
<tr><td>a1</td><td><code>cycles</code></td><td>核心週期，整組的第一個事件</td></tr>
<tr><td>a2</td><td><code>CYCLES_L1D_MISS</code></td><td>有 L1D miss 還沒回來的週期</td></tr>
<tr><td>a3</td><td><code>STALLS_L1D_MISS</code></td><td>上面那種週期裡，核心停住的</td></tr>
<tr><td>a4</td><td><code>STALLS_L3_MISS</code></td><td>有 L3 miss 還沒回來、核心停住的週期</td></tr>
<tr><td>a5</td><td><code>STALLS_TOTAL</code></td><td>所有核心停住的週期</td></tr>
</tbody>
</table>

<div class="after">

只在等 ＝ `STALLS_L1D_MISS`，邊算邊等 ＝ `CYCLES_L1D_MISS` − `STALLS_L1D_MISS`，沒在等 ＝ `cycles` − `CYCLES_L1D_MISS`

</div>

::note::
a2 到 a5 由 `IBTRACE_SEG_EVENTS` 給，可換成別的 CPU 的事件。

SPR 的編碼由 perfmon v1.41 的 JSON 產生。

自組的 L3「miss 在外」事件不用：單獨開時也讀成 cycles。

---
layout: textbook
chapter: Example · 一次迭代
class: adv mpi
---

# 實例 - 計算與在 MPI 裡等，計數器分不開

<table class="dense">
<thead><tr><th>窗口</th><th class="num">長度（ms）</th><th class="num">在 CPU 上</th><th class="num">沒在等</th><th class="num">停住 ÷ 週期</th></tr></thead>
<tbody>
<tr><td>rank 0 計算，MPI 外</td><td class="num">20.001</td><td class="num">1.000</td><td class="num">1.000</td><td class="num">0.612</td></tr>
<tr><td>rank 1 等 <code>MPI_Recv</code>，MPI 內</td><td class="num">20.003</td><td class="num">1.000</td><td class="num">1.000</td><td class="num">0.097</td></tr>
<tr><td>rank 0 睡眠，MPI 外</td><td class="num">20.056</td><td class="num">0.000</td><td class="num">—</td><td class="num">—</td></tr>
</tbody>
</table>

<div class="after">

Open MPI 在 `MPI_Recv` 裡一直輪詢，所以等的 20 ms 也全在 CPU 上，記憶體也沒在等。

計數器只分得出睡眠，計算和在 MPI 裡等，要靠 MPI 的邊界才分得開。

</div>

::note::
同一次迭代的兩個 rank，計數器開著。睡眠是另一個模式的同一次迭代。

在 CPU 上 ＝ task-clock ÷ 長度。沒在等 ＝（cycles − `CYCLES_L1D_MISS`）÷ cycles。

睡眠的窗口只有 4.47 µs 在 CPU 上，比例不列。

---
layout: textbook
chapter: Evidence · 計算節點
class: adv mpi
---

# 已知答案的驗證

<table class="dense">
<thead><tr><th>檢查</th><th>判準</th><th>結果</th></tr></thead>
<tbody>
<tr><td>筆數</td><td>程式計時的每個 MPI 呼叫剛好一筆</td><td>96 個 rank 都過</td></tr>
<tr><td>在區間內</td><td>記錄落在程式量的區間內，容許 1 µs</td><td>0 筆超出</td></tr>
<tr><td>晚送</td><td><code>Recv</code> 在 19.5–22 ms，MPI 外在 CPU 上 ≥ 0.9</td><td>20.001–20.002 ms，1.000</td></tr>
<tr><td>同步點</td><td>第二個 <code>Barrier</code> 在 14.5–17 ms</td><td>15.000–15.001 ms</td></tr>
<tr><td>非阻塞</td><td>計算空檔 19.9–21 ms 與 4.9–6 ms</td><td>20.001–20.002、5.001–5.002 ms</td></tr>
<tr><td>睡眠</td><td><code>Recv</code> 在 19.5–22 ms，MPI 外在 CPU 上 ≤ 0.1</td><td>20.054–20.057 ms，0.000</td></tr>
<tr><td>輪詢</td><td>折疊次數 ＋ 記錄筆數 ＝ 程式數的次數</td><td>6 次都相等</td></tr>
<tr><td>狀態加總</td><td>cfg ＋ MPI 外 ＋ MPI 內 ＝ 牆鐘</td><td>48 個 rank 都剛好相等</td></tr>
<tr><td>真程式</td><td>沒攔到的函式 0，沒有掉記錄</td><td>lu.S、mg.S、miniFE 都過</td></tr>
</tbody>
</table>

::note::
2 個 rank 在同一節點，rank 0 算 20 ms、rank 1 算 5 ms，20 次迭代，C 與 Fortran、計數器開與不開，各跑 3 次。

網卡路徑沒測到：只用 rc 的 48 個 run 在 `MPI_Init` 失敗。

---
layout: textbook
chapter: Evidence · 成本與偏差
class: adv mpi
---

# 成本與單一窗口的偏差

<table class="dense">
<thead><tr><th>項目</th><th class="num">每次迭代（ns）</th><th class="num">每個 MPI 呼叫（ns）</th></tr></thead>
<tbody>
<tr><td>包裝</td><td class="num">93</td><td class="num">23</td></tr>
<tr><td>寫記錄</td><td class="num">191</td><td class="num">48</td></tr>
<tr><td>逐段讀計數器</td><td class="num">4,350</td><td class="num">1,088</td></tr>
</tbody>
</table>

<div class="after">

輪詢的例子：一次 `MPI_Test` 結束時寫出的兩筆裡，MPI 外的 task-clock 比它的長度多 105.9 µs，MPI 內少 105.1 µs。中間折疊了 18,439 次輪詢，平均每次約 5.7 ns。

時鐘與計數器不是同一刻讀，每次進出都有一點 CPU 時間被算到另一邊，加總時抵消（推論）。單一窗口要準，可能要改用 perf 自己記的時間。

</div>

::note::
每次迭代 4 個 MPI 呼叫，不 trace 時 556 ns。成本由六種設定的差算出，每種 3 次、2 個 rank 的中位數。

兩個窗口的長度合計 20,001,646 ns，task-clock 合計 20,002,468 ns。

---
layout: rows
chapter: Next
class: adv mpi
items:
  - label: 待送
    title: Arm 節點普查
    text: 只蒐集事件與讀數，要從 Arm 的登入節點送出。
  - label: 待測
    title: 網卡路徑
    text: 只用 rc 時 UCX 找不到輔助傳輸，要另選設定再測。
  - label: 待決定
    title: 窗口的時間
    text: 改用 perf 的 time_enabled，單一窗口較準，加總要重新驗證。
  - label: 之後
    title: 真程式的狀態
    text: 在 MPI 外的時間上，看只在等、邊算邊等、沒在等各佔多少。
---

# 下一步
