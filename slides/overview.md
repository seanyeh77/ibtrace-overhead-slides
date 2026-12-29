---
theme: none
title: ibtrace · 總整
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
subtitle: 叢集上的平行程式，時間花在哪裡，改哪裡會變快
---

# ibtrace：從量測到建議

---
layout: textbook
chapter: Motivation · 情境
class: adv ov
clicks: 2
---

# 同一個程式只改 rank 的擺放，時間就差很多

<OvPlacement :bars="false" />

<AdvStakes :only="['MG']" :so="false" :crowd-at="2" :width="1264" fix-label="平均分散" crowd-label="集中在網卡旁" cond="" />

::note::
<Note :notes="[
  ['MG：NPB 裡的多重網格程式，下一章說明。', 'rank：平行程式的一個行程。預設不把 rank 固定在核心上。'],
  ['平均分散：每個 NUMA node 2 個 rank，時間少 60.0 %。'],
  ['集中在網卡旁：14 個 rank 在網卡的 NUMA node，時間多 55.2 %。', '兩者各自和同一個實驗的預設比。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 2
---

# 實驗使用的測試程式

LU、BT、MG 來自 NASA 的 NAS Parallel Benchmarks（NPB），allreduce、alltoall 來自俄亥俄州立大學的 OSU Micro-Benchmarks。

<ArchTable :head="['程式', '全名', '做什麼', '通訊']" :at="[1, 1, 1, 2, 2]" :rows="[
  ['MG', 'MultiGrid', '求三維空間中的穩態分布（例如溫度）', '近與遠的交換'],
  ['LU', 'Lower-Upper Gauss-Seidel solver', '模擬三維流體，依固定順序逐點更新', '大量小訊息'],
  ['BT', 'Block Tri-diagonal solver', '模擬三維流體，沿 x、y、z 逐線求解', '少量大訊息'],
  ['allreduce', 'osu_allreduce', '各 rank 的數字逐項相加，發給每個 rank', '所有 rank 一起'],
  ['alltoall', 'osu_alltoall', '每個 rank 送一塊資料給每個 rank', '每一對 rank'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 5
---

# MG（MultiGrid）的想法：粗網格傳得遠，細網格修細節

<OvWhyMG />

::note::
<Note :notes="[
  ['同一塊板子的中間一排，用 25 點和 7 點各算一次。', '綠色：左邊的影響已傳到。'],
  ['一輪只傳到隔壁的點。', '粗網格的隔壁比較遠，一輪等於 4 格。'],
  ['6 輪後粗網格已到右邊，細網格才走 6 格。'],
  ['細網格要 24 輪，而且每輪要算的點多很多。'],
  ['粗網格算出每一帶還差多少度。', '虛線：同一個位置。'],
  ['兩點之間補上，加回細網格，再算幾輪修細節。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# MG（MultiGrid）的計算：求解 Poisson 方程

<OvCalcMGcycle />

::note::
<Note :notes="[
  ['每一點等於四個鄰居的平均。', '下面兩排是虛線那一排的溫度與誤差（答案減目前值）。'],
  ['靠近左邊的誤差很快消失，剩下平滑的一大片，縮得很慢。'],
  ['粗網格點少，算這片誤差很便宜。', '黑線是它的結果，和灰色長條幾乎重合。'],
  ['加回細網格再取幾輪平均，誤差大幅下降。', '實際的 MG 用多層網格。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# MG（MultiGrid）的通訊：格點不夠分時，交換對象變遠

<OvAppMG />

::note::
<Note :notes="[
  ['一格是一個 rank，黑點是格點。', '綠線：和相鄰的 rank 交換邊界。'],
  ['同一塊板子，格點減半。', '每個 rank 剩 1 個，仍和鄰居交換。'],
  ['只剩 4 個格點，白色的 rank 分不到。', '有格點的 rank 和隔一格的 rank 交換。'],
  ['回到細網格。結果留在各自的 rank，不合併。', '實際是三維，層數更多。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# LU（Lower-Upper Gauss-Seidel solver）的計算

<OvCalcLU />

::note::
<Note :notes="[
  ['網格的一個切面。LU 模擬三維可壓縮流體。'],
  ['更新一個點時，左邊與上面已是新值，右邊與下面還是舊值。'],
  ['同一條對角線可以一起算，下一條要等這一條。'],
  ['再從反方向掃一次。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# LU（Lower-Upper Gauss-Seidel solver）的通訊

<OvAppLU />

::note::
<Note :notes="[
  ['每個 rank 負責一根直立的柱子。'],
  ['一條對角線算完，才把邊界送給右邊與下面的 rank（波前）。'],
  ['往回掃：從反方向再推一次。'],
  ['每則訊息 40 bytes，訊息數量很多。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# BT（Block Tri-diagonal solver）的計算

<OvCalcBT />

::note::
<Note :notes="[
  ['網格的一個切面。每個點有 5 個未知數。'],
  ['x 方向的每條線單獨解，矩陣是區塊三對角（5×5 區塊）。'],
  ['再解 y 方向的線。'],
  ['最後解 z 方向，一個時間步結束。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# BT（Block Tri-diagonal solver）的通訊

<OvAppBT />

::note::
<Note :notes="[
  ['一個切面、3 個 rank。', '每一列、每一行都有每個 rank 的格子。'],
  ['沿 x 解：每個 rank 同時有事做，一格解完才把整個面送給下一格。'],
  ['沿 y 再解一次。'],
  ['最後沿 z。每則訊息是一整個面，少而大。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# allreduce（osu_allreduce）：集體歸約通訊

<OvAppColl kind="allreduce" />

::note::
<Note :notes="[
  ['4 個 rank。程式反覆呼叫 MPI_Allreduce 並計時。'],
  ['每個 rank 的向量加總，演算法由 MPI 函式庫決定。'],
  ['每個 rank 都拿到同一個總和。'],
  ['E1：每次 4 MB，重複 200 次。'],
]" />

---
layout: textbook
chapter: Background · 程式
class: adv ov
clicks: 3
---

# alltoall（osu_alltoall）：所有 rank 兩兩交換資料

<OvAppColl kind="alltoall" />

::note::
<Note :notes="[
  ['4 個 rank。「0 to 2」是 rank 0 給 rank 2 的一塊。'],
  ['每一塊送到目的地，像矩陣轉置。'],
  ['每一對 rank 之間都有通訊。'],
  ['E1：每次 1 MiB，重複 200 次。'],
]" />

---
layout: textbook
chapter: Motivation · 缺口
class: adv ov
clicks: 3
---

# 現有工具回答時間花在哪，不回答改了會快多少

<ArchTable :head="['做法', '回答的問題', '缺少的']" hot :rows="[
  ['硬體計數器（<code>perf</code>）', 'CPU 在算還是在等', '和設定的關係'],
  ['MPI profiler', '每種通訊佔多少時間', '改了能省多少'],
  ['每種設定都跑一次', '哪個最快', '組合太多，每次佔整台機器'],
]" />

::note::
<Note :notes="[
  ['三種現有做法。'],
  ['計數器看得到 CPU 在算還是在等。'],
  ['profiler 看得到時間花在哪種通訊。'],
  ['這個專題的目標：只錄一次，指出要改哪個設定，並用實際執行確認。'],
]" />

---
layout: objectives
chapter: Overview
class: adv ov
---

# 報告內容

1. 量測工具：看清楚程式在做什麼，又不干擾它
2. 預測收益的嘗試：做到的與做不到的
3. 從真實預設出發的診斷：分類為什麼不準
4. 回頭把量測做準：每個 rank 的時間組成

---
layout: section
number: 1
chapter: Part 1 · 量測工具
class: adv ov
question: 能不能看清楚程式在做什麼，又不干擾它？
---

# 量測工具

---
layout: textbook
chapter: Part 1 · 背景
class: adv ov
---

# 背景名詞

| 名詞 | 意思 |
| --- | --- |
| rank | 平行程式的一個行程，各自算一塊資料 |
| MPI | rank 之間交換資料的函式庫介面 |
| UCX、verbs | MPI 底下負責傳輸的兩層函式庫 |
| 網卡（HCA） | InfiniBand 網卡，一台有 8 張 |
| NUMA node | 一台機器分成 8 區，跨區讀記憶體較慢 |
| 綁核 | 把每個 rank 固定在某些 CPU 核心上 |

---
layout: figure
chapter: Part 1 · 架構
class: adv ov
clicks: 2
takeaway: tracer 在使用者空間攔截呼叫，寫進共享記憶體的環狀緩衝區（ring），另一個行程 ibmon 負責存檔與取樣網卡。
---

# ibtrace 的架構

<OvArch />

---
layout: textbook
chapter: Part 1 · 代價
class: adv ov
clicks: 3
---

# 量測的代價，以及它改不改變答案

<ArchTable :head="['項目', '實測']" :at="[1, 1, 2, 3]" hot :rows="[
  ['每個 MPI 呼叫：包裝、寫記錄', '23 ns、48 ns'],
  ['每個 MPI 呼叫：讀計數器', '99 ns'],
  ['整個執行：開 tracer 多出的時間', '0–21 %，幾乎固定'],
  ['開與不開 tracer，瓶頸造成的變慢', '比值中位數 1.02（32 對）'],
]" />

::note::
<Note :notes="[
  ['前兩列是目前的版本，後兩列是預測模型評估時的版本與叢集。'],
  ['每個 MPI 呼叫多花的時間。'],
  ['整個執行多出的時間，幾乎固定。'],
  ['比值接近 1：開 tracer 不改變瓶頸大小，例外是 NUMA 錯置（0.79）。'],
]" />

---
layout: textbook
chapter: Part 1 · 正確性
class: adv ov
---

# 記錄的正確性

| 檢查 | 做法 |
| --- | --- |
| 優化不改輸出 | 同一份輸入，優化前後的記錄逐筆相同 |
| fork 之後 | 子行程的記錄帶自己的 pid |
| 已知答案的 MPI 程式 | 算 X ms、等 Y ms，量出的時間對得上 |
| 兩種傳輸路徑 | 共享記憶體與網卡路徑都測過 |

::note::
三次測試（預設傳輸、網卡路徑、新的計數器讀法）都通過判準。

---
layout: rows
chapter: Part 1 · 評估方法
class: adv ov
numbered: true
reveal: true
clicks: 3
items:
  - title: 事先寫定
    text: 規則、清單與分析程式在看到結果之前凍結，結果出來後不改。
  - title: 實際去改
    text: 正確答案是真的做那個改變，重複執行，量出時間差與 95 % 區間。
  - title: 和簡單基準比
    text: 例如永遠回答同一個類別，比不過基準就算方法不夠好。
  - title: 照實報告
    text: 看到結果之後的修改都記成偏離，不改寫已經做完的判定。
---

# 評估方法：後面每一部分都照這個做

---
layout: section
number: 2
chapter: Part 2 · 預測收益
class: adv ov
question: 只錄一次，能不能預測改一個設定會快多少？
---

# 預測收益的嘗試

---
layout: figure
chapter: Part 2 · 想法
class: adv ov
clicks: 2
takeaway: 每次同步都要等最慢的 rank，只有讓最慢的 rank 變快，才會省到時間（數字為舉例）。
---

# 關鍵路徑：只有最慢的 rank 變快才省時間

<OvCritical />

---
layout: rows
chapter: Part 2 · 做法
class: adv ov
numbered: true
reveal: true
clicks: 3
items:
  - title: 切成一圈一圈
    text: 找出主迴圈，用第幾圈對齊各 rank。
  - title: 算每圈省多少
    text: 每個 rank、每一圈，各算拿掉瓶頸後少花的時間。
  - title: 取最慢的 rank
    text: 同一圈只看最慢的 rank，因為其他 rank 要等它。
  - title: 加總
    text: 所有圈加起來，再加上迴圈前後的部分。
---

# 預測的做法

---
layout: figure
chapter: Part 2 · 結果
class: adv ov
clicks: 3
takeaway: 五組的方向都對，但都低估約 100–145 ms。ΔT 為正代表改了之後變快。
---

# 預測得到的：搶 CPU 與 BT 的網卡設定

<OvPredict :rows="[
  { label: 'MG · CPU contention', measured: 321.61, lo: 309.79, hi: 355.29, predicted: 220.21, status: 'ok' },
  { label: 'LU · CPU contention', measured: 1671.67, lo: 1648.25, hi: 1686.76, predicted: 1560.10, status: 'ok' },
  { label: 'BT · CPU contention', measured: 2139.97, lo: 2114.36, hi: 2166.47, predicted: 2029.71, status: 'ok' },
  { label: 'BT · 8 NICs to 4 same-side', measured: 626.41, lo: 532.08, hi: 704.41, predicted: 501.49, status: 'ok' },
  { label: 'BT · 8 NICs to 2 same-side', measured: 760.87, lo: 677.80, hi: 846.35, predicted: 615.84, status: 'ok' },
]" :min="0" :max="2400" :step="400" />

---
layout: figure
chapter: Part 2 · 結果
class: adv ov
clicks: 3
takeaway: MG、LU 的網卡設定不是不預測就是模型出錯，NUMA 錯置與外來流量預測的方向或大小不對。
---

# 預測不出或預測錯的

<OvPredict :rows="[
  { label: 'MG · 8 NICs to 4 same-side', measured: 371.50, lo: 324.06, hi: 403.35, predicted: null, status: 'none' },
  { label: 'MG · 8 NICs to 2 same-side', measured: 468.78, lo: 421.22, hi: 521.10, predicted: null, status: 'none' },
  { label: 'LU · 8 NICs to 4 same-side', measured: 404.01, lo: 379.48, hi: 474.21, predicted: null, status: 'error' },
  { label: 'LU · 8 NICs to 2 same-side', measured: 548.90, lo: 529.36, hi: 613.29, predicted: null, status: 'error' },
  { label: 'LU · NUMA misplacement', measured: -25.68, lo: -52.06, hi: -1.37, predicted: 9.14, status: 'ok' },
  { label: 'LU · competing traffic', measured: 6.03, lo: -18.76, hi: 47.07, predicted: 116.42, status: 'ok' },
]" :min="-100" :max="900" :step="100" />

---
layout: rows
chapter: Part 2 · 可信度
class: adv ov
items:
  - label: 瓶頸
    title: 是製造出來的
    text: 正確答案來自刻意放進去的瓶頸，不是程式自然遇到的。
  - label: 起點
    title: 不是預設
    text: 8 張網卡是測試用的設定，UCX 預設只走同側 2 張。
  - label: 範圍
    title: 3 個程式、1 個叢集
    text: NPB 的 MG、LU、BT，共 18 組，每次執行只有 1–2 秒。
  - label: 對照
    title: 自己寫的簡單規則
    text: 比較的是只看網卡計數器與只看 profiler 的規則，不是現成工具。
---

# 這個結果還不夠可信的原因

---
layout: statement
chapter: Part 2 · 教訓
class: adv ov
---

# 教訓：要從使用者真實的預設出發

預測模型的路線就此停止，改成在真實預設下找瓶頸。

---
layout: section
number: 3
chapter: Part 3 · 真實預設
class: adv ov
question: 在大家實際用的設定下，瓶頸在哪，能不能自動判斷？
---

# 從真實預設出發的診斷

---
layout: textbook
chapter: Part 3 · 真實預設
class: adv ov
clicks: 4
---

# 真實預設下的兩個發現

<AdvStakes fix-label="平均分散到 8 個 NUMA node（固定規則）" crowd-label="集中在網卡旁（舊版的建議）" cond="4 台、每台 16 rank，各和預設（不綁核）比" />


::note::
LU、BT、MG 來自 NPB，allreduce、alltoall 來自 OSU。

---
layout: figure
chapter: Part 3 · advise
class: adv ov
clicks: 4
takeaway: 先分類，只在那一類裡提候選，經過驗證與確認兩批執行才成為建議。
---

# advise：先分類，驗證後才建議

<AdvFlow />

---
layout: textbook
chapter: Part 3 · 類別
class: adv ov
clicks: 4
---

# 四個類別與判斷依據

<ArchTable :head="['類別', '判斷依據', '候選的改法']" hot :rows="[
  ['記憶體位置', '換過 NUMA node，遠端記憶體多，綁在原地較快', '平均分散、綁在原地'],
  ['記憶體頻寬', '每台 rank 數改變時，計算時間跟著變', '平均分散、rank 減半、節點減半'],
  ['網路', '通訊佔多數，網卡忙或通訊隨 rank 增加', 'rank 減半、節點減半'],
  ['CPU', '計算佔多數，兩個記憶體類別都不成立', '只回報'],
]" />

::note::
通訊比例取所有 rank 中最小的，也就是計算最久的那一個。

---
layout: textbook
chapter: Part 3 · 結果
class: adv ov
clicks: 2
---

# 評估結果：分類比簡單基準差

<ArchCompare :min="0" :max="100" :base="0" :ticks="[50, 100]" tick-suffix=" %" :label-w="330"
  :series="[{ name: '分類正確', at: 1 }, { name: '簡單基準', at: 2, color: 'muted' }]"
  :rows="[
    { label: '試點 · 8 個程式', values: [62.5, 75], text: ['5 / 8', '6 / 8'] },
    { label: '雙 NUMA · 4 個程式', values: [25, 50], text: ['1 / 4', '2 / 4'] },
    { label: '塞滿節點 · 2 個程式', values: [50, null], text: ['1 / 2', ''] },
  ]" />

::note::
<Note :notes="[
  ['三種情境，每個程式判斷一次類別。'],
  ['分類正確的比例。'],
  ['簡單基準：一律回答「記憶體頻寬」，兩種情境都比分類好。', '試點與雙 NUMA 節點用修正前的規則，塞滿節點用修正後的規則，只跑了 2 個程式，沒有基準。'],
]" />

---
layout: figure
chapter: Part 3 · 原因
class: adv ov
clicks: 5
takeaway: CPU 常一邊算一邊等，只看總時間或總次數分不出這些重疊，所以分類不準。
---

# 分類不準的原因：在算與在等會重疊

<OvOverlap />

---
layout: section
number: 4
chapter: Part 4 · 時間組成
class: adv ov
question: 每個 rank 的時間，各花在 CPU、記憶體、網路、Disk 多少？
---

# 回頭把量測做準

---
layout: textbook
chapter: Part 4 · 計數器
class: adv ov
clicks: 2
---

# 硬體計數器：能用與不能用的

<ArchTable :head="['項目', '結果']" :at="[1, 1, 1, 2, 2, 2]" :rows="[
  ['程式內讀與 <code>perf stat</code> 比', '次數多的事件差 ≤ 0.01 %'],
  ['遠端記憶體的比例', '本地約 0，遠端 1.00，分得開'],
  ['調整 CPU 頻率', '實測頻率和設定一致'],
  ['整台的 uncore 事件', '權限不足，開不起來'],
  ['VTune', '需要驅動程式或更高權限'],
  ['同時開的事件', '加到 8 個一般事件就開始輪流計數'],
]" />

::note::
<Note :notes="[
  ['硬體計數器在這個叢集上的測試。'],
  ['前三項能用。'],
  ['後三項不能用，或有限制。'],
]" />

---
layout: textbook
chapter: Part 4 · 驗證
class: adv ov
clicks: 2
---

# 已知答案的驗證：重疊越多，誤差越大

<ArchCompare :min="0.95" :max="1.1" :label-w="300"
  base-label="計數器 = 參考值" low-label="計數器偏低" high-label="計數器偏高"
  :rows="[
    { label: '只在等 · L1D', values: [0.9716], text: ['−2.8 %'], at: 1 },
    { label: '只在等 · L3', values: [0.9964], text: ['−0.3 %'], at: 1 },
    { label: '沒在等', values: [0.9977], text: ['−0.2 %'], at: 1 },
    { label: '重疊少', values: [1.0062], text: ['+0.6 %'], at: 2 },
    { label: '重疊多', values: [1.0685], text: ['+6.9 %'], at: 2 },
  ]" />

::note::
<Note :notes="[
  ['參考值：同一程式的另一種量法，例如每步的時間。'],
  ['只在等或沒在等：差最多 2.8 %。', '只在等的四個程式，計數器與參考值的排序相同。'],
  ['邊算邊等：重疊越多，計數器偏高越多。'],
]" />

---
layout: figure
chapter: Part 4 · MPI 層
class: adv ov
clicks: 2
takeaway: C 與 Fortran 進來是兩條不同的路，兩條都攔截，才看得到每個 MPI 呼叫的起點與終點。
---

# MPI 層：C 與 Fortran 兩條攔截路徑

<MpiPaths />

---
layout: textbook
chapter: Part 4 · 讀法
class: adv ov
clicks: 4
---

# 在進出 MPI 的地方讀計數器

<SegTimeline />

::note::
<Note :notes="[
  '一個 rank 的一段時間：MPI 外與 MPI 內交替。',
  '每次進入與離開 MPI，各讀一次整組計數器。',
  '兩次讀數相減，加到 MPI 外或 MPI 內。',
  '有記錄的 MPI 呼叫結束時，兩個總和各寫成一筆。',
  '圖中的數字是舊讀法的實測值。',
]" />

---
layout: figure
chapter: Part 4 · 讀法
class: adv ov
clicks: 3
takeaway: 舊讀法的空隙會算錯窗口。新讀法同一刻讀，每次 99 ns，最大偏差 364 ns。
---

# 時鐘與計數器在同一刻讀

<OvSample />

---
layout: rows
chapter: Part 4 · 限制
class: adv ov
items:
  - label: 定義
    title: 重疊的時間算給誰
    text: 邊算邊等要單獨一格，還是算給計算或記憶體，還沒定。
  - label: Disk
    title: 還沒攔截 I/O
    text: 寫檔的時間混在其他類別裡，分不出來。
  - label: 執行緒
    title: 其他執行緒量不到
    text: OpenMP 這類程式，只有呼叫 MPI 的執行緒有計數器。
  - label: 規模
    title: 只測過 2 個 rank
    text: 整台 112 個 rank 同時讀計數器，還沒測過。
---

# 還沒解決的問題

---
layout: textbook
chapter: Summary · 總整
class: adv ov
---

# 已驗證與未驗證

| 部分 | 已驗證 | 未驗證或不成立 |
| --- | --- | --- |
| 量測工具 | 干擾小，記錄正確 | — |
| 預測收益 | 搶 CPU、BT 網卡 | 製造的瓶頸之外 |
| 分類 | — | 比簡單基準差 |
| 時間組成 | 只在等、沒在等、MPI 邊界 | 重疊、Disk、多執行緒 |

---
layout: rows
chapter: Summary · 下一步
class: adv ov
numbered: true
reveal: true
clicks: 3
items:
  - title: 量時間組成
    text: 重疊單獨一格，找出「只在等」最多的部分。
  - title: 提出候選
    text: 只在那一類裡提可以改的設定。
  - title: 實際執行
    text: 和原本的設定比，重複幾次，確認不是雜訊。
  - title: 確認原因
    text: 改完再量一次，省下的時間要來自預期的那一類。
---

# 下一步：回答改哪裡會變快

---
layout: end
chapter: Summary
class: adv ov
next: 量測工具已驗證，下一步是用它回答改哪裡會變快
---

# Q&A
