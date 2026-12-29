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
chapter: 問題 · 情境
class: adv ov
clicks: 2
---

# 同一個測試程式（MG）只改 rank 的擺放，時間就差很多

<OvPlacement :bars="false" result />

::note::
<Note :notes="[
  ['rank：平行程式的一個行程。', 'NUMA node：一台機器分成 8 區，跨區讀記憶體較慢。', '預設不綁核，rank 可能被移到任何核心。'],
  ['把 rank 固定在核心上，每個 NUMA node 放 2 個。', '時間和同一個實驗的預設比。'],
  ['NIC 是網卡。', '集中在網卡旁反而慢，無法只靠直覺選擇，需要量測。'],
]" />

---
layout: textbook
chapter: 問題 · 例子
class: adv ov
clicks: 4
---

# MG（MultiGrid）的計算與通訊

<p class="ov-goal">目的：求三維空間的穩態分布（例如溫度），測試大量讀寫記憶體與遠近交換。</p>

<OvAppMG />

::note::
<Note :notes="[
  ['MG 出自 NASA 的測試程式集 NPB。', '網格的一個切面，分給 16 個 rank。', '算一個點，要讀它周圍的點。'],
  ['有些點在隔壁的 rank，所以要和隔壁交換邊界。'],
  ['格點減半，用同樣的方式算，仍和隔壁交換。'],
  ['只剩 4 個格點，白色的 rank 沒有事做。', '有格點的 rank 隔一格交換。'],
  ['把結果逐層加回較細的網格，再算一次。', '一來一回是一圈，重複多圈。'],
]" />

---
layout: textbook
chapter: 問題 · 缺口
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
layout: textbook
chapter: Overview
class: adv ov
clicks: 4
---

# 報告內容：不改程式碼，改哪裡會變快

<ArchTable :head="['部分', '要回答的問題', '目前的結果']" hot :rows="[
  ['1 量測工具', '能不能看清楚程式在做什麼，又不干擾它', '可以，記錄經過檢查'],
  ['2 預測收益', '能不能算出改一個設定會快多少', '部分準確，瓶頸是製造出來的'],
  ['3 瓶頸分類', '能不能先判斷程式慢在哪一類', '比簡單基準差，計算與等待分不開'],
  ['4 時間組成', '怎麼把計算與等待分開', '部分驗證，尚未完成'],
]" />

---
layout: section
number: 1
chapter: Part 1 · 量測工具
class: adv ov
question: 能不能看清楚程式在做什麼，又不干擾它？
---

# 量測工具

---
layout: figure
chapter: Part 1 · 架構
class: adv ov
clicks: 2
takeaway: MPI 的資料經 UCP、UCT、verbs 到網卡（HCA）。tracer 攔截這些呼叫，由 ibmon 存檔。
---

# ibtrace 的架構

<OvArch />

---
layout: figure
chapter: Part 1 · MPI 層
class: adv ov
clicks: 2
takeaway: MPI 是 rank 交換資料的介面。C 與 Fortran 的呼叫路徑不同，兩條都攔截，記錄才完整。
---

# MPI 層：C 與 Fortran 兩條攔截路徑

<MpiPaths />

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
clicks: 3
---

# 已知答案的測試：量到的等待和安排的相同

<OvKnown />

::note::
<Note :notes="[
  ['自寫的測試程式：rank 0 計算 20 ms 後送出資料。', 'rank 1 從同一刻開始等。'],
  ['rank 1 應該等約 20 ms，合格範圍在執行前訂好。'],
  ['同一台的 rank 預設用共享記憶體傳資料。'],
  ['強制改走網卡，再測一次。', '兩條路徑由不同的程式碼傳輸，所以分開測。'],
]" />

---
layout: textbook
chapter: Part 1 · 正確性
class: adv ov
clicks: 4
---

# 其他的正確性檢查

<ArchTable :head="['要防止的錯誤', '檢查方法', '結果']" hot :rows="[
  ['漏記或重複記', '和程式自己計時的 MPI 呼叫比對', '每個呼叫剛好一筆'],
  ['時間對不上總和', 'MPI 內與 MPI 外的時間相加', '和總時間完全相等'],
  ['子行程記到父行程', '<code>fork</code> 時清除記住的行程編號', '記錄帶子行程自己的編號'],
  ['優化改變輸出', '同一份輸入，比對優化前後的輸出', '285 個緩衝區完全相同'],
]" />

---
layout: section
number: 2
chapter: Part 2 · 預測收益
class: adv ov
question: 看得清楚之後，能不能算出改一個設定會快多少？
---

# 預測收益的嘗試

---
layout: rows
chapter: Part 2 · 評估方法
class: adv ov
numbered: true
reveal: true
clicks: 3
items:
  - title: 先寫定規則
    text: 設定清單、判斷標準與分析程式先存檔鎖定，再送出執行。
  - title: 實際改設定
    text: [例：MG 改成平均分散，新舊設定各執行 10 次。, 時間少 60.0 %，95 % 區間 56.4–63.2 %。]
  - title: 和簡單基準比
    text: [例：判斷 8 個程式慢在哪一類，工具答對 5 個。, 一律回答同一類可答對 6 個，所以工具不合格。]
  - title: 寫明偏離
    text: 例：原訂分類不合格就停止，後來改成先修正再重評一次，報告照實寫出。
---

# 評估方法：每一部分都用同一套規則

---
layout: textbook
chapter: Part 2 · 程式
class: adv ov
clicks: 4
---

# LU（Lower-Upper Gauss-Seidel solver）的計算與通訊

<p class="ov-goal">目的：模擬三維流體，依固定順序逐點更新，測試大量小訊息。</p>

<OvAppLU />

::note::
<Note :notes="[
  ['預測使用 MG、LU、BT，都出自 NPB。', '網格的一個切面，分給 16 個 rank。'],
  ['更新一個點，要用左邊與上面剛算好的新值。', '這兩個點可能在隔壁的 rank，要等它送來。'],
  ['從左上角開始。一個 rank 算完，才把邊界送給右邊與下面。', '號碼相同的點同時算。'],
  ['再從右下角反方向掃一次。'],
  ['每則訊息只有 40 bytes，訊息數量很多。'],
]" />

---
layout: textbook
chapter: Part 2 · 程式
class: adv ov
clicks: 5
---

# BT（Block Tri-diagonal solver）的計算與通訊

<p class="ov-goal">目的：模擬三維流體，沿 x、y、z 逐線求解，測試少量大訊息。</p>

<OvAppBT />

::note::
<Note :notes="[
  ['空間分成 x（左右）、y（上下）、z（前後）。', '點的位置固定，每個點有 5 個未知數。'],
  ['切成 27 格，9 個 rank 各負責 3 格，號碼相同的是同一個 rank。', '每往後一層，排法錯開一格。'],
  ['沿 x：一格解完，把整個面送給右邊的格子。', '每一步 9 個 rank 都在計算。'],
  ['沿 y：由上往下，9 個 rank 仍然都在計算。'],
  ['沿 z：由前往後，送給下一層的同一格。', '三個方向都解完是一個時間步，訊息少而大。'],
  ['對照：每個 rank 負責一整列。', '沿 y 時每一步只有 3 個 rank 在計算，其他 6 個在等。'],
]" />

---
layout: figure
chapter: Part 2 · 想法
class: adv ov
clicks: 2
takeaway: 每次同步都要等最慢的 rank，只有讓最慢的 rank 變快，才會省到時間。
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

::note::
這一部分在另一個叢集執行，每台有 8 張網卡。

改變也不同：移走干擾，或減少使用的網卡。

---
layout: figure
chapter: Part 2 · 結果
class: adv ov
clicks: 3
takeaway: 前三組是忙迴圈和 rank 1 共用一個核心，把忙迴圈移到隔壁核心。後兩組是 8 張網卡改用同側的 4 張或 2 張。五組的方向都對，但都低估約 100–145 ms。
---

# 預測得到的：核心被佔用與 BT 的網卡設定

<OvPredict :rows="[
  { label: 'MG · busy loop on rank 1\'s core', measured: 321.61, lo: 309.79, hi: 355.29, predicted: 220.21, status: 'ok' },
  { label: 'LU · busy loop on rank 1\'s core', measured: 1671.67, lo: 1648.25, hi: 1686.76, predicted: 1560.10, status: 'ok' },
  { label: 'BT · busy loop on rank 1\'s core', measured: 2139.97, lo: 2114.36, hi: 2166.47, predicted: 2029.71, status: 'ok' },
  { label: 'BT · 8 NICs to 4 same-side', measured: 626.41, lo: 532.08, hi: 704.41, predicted: 501.49, status: 'ok' },
  { label: 'BT · 8 NICs to 2 same-side', measured: 760.87, lo: 677.80, hi: 846.35, predicted: 615.84, status: 'ok' },
]" :min="0" :max="2400" :step="400" />

---
layout: figure
chapter: Part 2 · 結果
class: adv ov
clicks: 3
takeaway: 前四組是 8 張網卡改用同側的 4 張或 2 張，模型不預測或出錯。後兩組是綁回靠近網卡的 CPU、停止外來流量，預測的方向或大小不對。
---

# 預測不出或預測錯的

<OvPredict :rows="[
  { label: 'MG · 8 NICs to 4 same-side', measured: 371.50, lo: 324.06, hi: 403.35, predicted: null, status: 'none' },
  { label: 'MG · 8 NICs to 2 same-side', measured: 468.78, lo: 421.22, hi: 521.10, predicted: null, status: 'none' },
  { label: 'LU · 8 NICs to 4 same-side', measured: 404.01, lo: 379.48, hi: 474.21, predicted: null, status: 'error' },
  { label: 'LU · 8 NICs to 2 same-side', measured: 548.90, lo: 529.36, hi: 613.29, predicted: null, status: 'error' },
  { label: 'LU · bound to the far CPU', measured: -25.68, lo: -52.06, hi: -1.37, predicted: 9.14, status: 'ok' },
  { label: 'LU · extra traffic on its NIC', measured: 6.03, lo: -18.76, hi: 47.07, predicted: 116.42, status: 'ok' },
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

預測只在部分情況準確，瓶頸也是製造出來的。接下來改在真實的預設下，先判斷程式慢在哪一類。

---
layout: section
number: 3
chapter: Part 3 · 真實預設
class: adv ov
question: 算不準收益時，能不能先判斷程式慢在哪一類？
---

# 從真實預設出發的診斷

---
layout: textbook
chapter: Part 3 · 程式
class: adv ov
clicks: 3
---

# allreduce（osu_allreduce）：集體歸約通訊

<p class="ov-goal">目的：測量把所有 rank 的數字加總、再發給每個 rank 要花多久。</p>

<OvAppColl kind="allreduce" />

::note::
<Note :notes="[
  ['出自 OSU Micro-Benchmarks，只做通訊。', '4 個 rank 反覆呼叫 MPI_Allreduce 並計時。'],
  ['每個 rank 的向量加總，演算法由 MPI 函式庫決定。'],
  ['每個 rank 都拿到同一個總和。'],
  ['E1：每次 4 MB，重複 200 次。'],
]" />

---
layout: textbook
chapter: Part 3 · 程式
class: adv ov
clicks: 3
---

# alltoall（osu_alltoall）：所有 rank 兩兩交換資料

<p class="ov-goal">目的：測量每個 rank 都送一塊資料給每個 rank 要花多久。</p>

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
chapter: Part 3 · 真實預設
class: adv ov
clicks: 4
---

# 真實預設下的兩個發現

<AdvStakes fix-label="平均分散到 8 個 NUMA node（固定規則）" crowd-label="集中在網卡旁（舊版的建議）" cond="4 台、每台 16 rank 與 1 張網卡，各和預設比" />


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
  ['三種情境，每個程式判斷一次類別。', '評估用另外選的程式，MG 只用在開發，不計分。'],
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
layout: textbook
chapter: Part 3 · 原因
class: adv ov
clicks: 3
---

# MG 變慢的原因：遠端記憶體只解釋一小部分

<ArchCompare mode="bar" :min="0" :max="40" :base="0" :label-w="420"
  :series="[{ name: '', at: 1 }]"
  :rows="[
    { label: 'spread, measured', values: [15.9694], text: ['16.0 s'], at: 1, hot: [1] },
    { label: 'plus remote memory, estimated', values: [17.9651], text: ['18.0 s'], at: 2, hot: [2] },
    { label: 'default, measured', values: [36.442], text: ['36.4 s'], at: 3, hot: [3] },
  ]" />

::note::
<Note :notes="[
  ['MG 重複 600 圈的執行時間，各執行 10 次取中位數。'],
  ['平均分散：資料都在 rank 自己的 NUMA node。'],
  ['預設下 47 % 的資料在別的 NUMA node。', '用實測的跨區代價估計，時間只多 12.5 %。'],
  ['實際多出 20.5 s，其中約 2.0 s 來自遠端記憶體。', '其餘的原因還分不出來，要先量出時間組成。'],
]" />

---
layout: section
number: 4
chapter: Part 4 · 時間組成
class: adv ov
question: 怎麼把計算與等待分開，知道時間花在哪裡？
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
| 預測收益 | 核心被佔用、BT 網卡 | 製造的瓶頸之外 |
| 分類 | — | 比簡單基準差 |
| 時間組成 | 只在等、沒在等、MPI 邊界 | 重疊、Disk、多執行緒 |

---
layout: textbook
chapter: Summary · 回到問題
class: adv ov
clicks: 4
---

# 回到 MG：目前能回答的與不能回答的

<ArchTable :head="['問題', '目前的答案', '依據']" hot :rows="[
  ['哪種擺放較快', '平均分散，時間少 60.0 %', '實際執行'],
  ['能不能事先算出來', '沒有測過擺放的改變', '模型只評估其他改變'],
  ['慢在哪一類', '沒有正式的判斷', '評估用的是其他程式'],
  ['為什麼變快', '遠端記憶體只占一小部分，其餘未知', '還沒有 MG 的時間組成'],
]" />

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
