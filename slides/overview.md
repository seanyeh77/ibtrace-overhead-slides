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
  ['硬體計數器（<code>perf</code>）', 'CPU 在算還是在等', '該改哪個設定'],
  ['MPI profiler', '每種通訊佔多少時間', '改了能省多少'],
  ['每種設定都跑一次', '哪個最快', '組合太多，每次佔整台機器'],
]" />

::note::
<Note :notes="[
  ['三種現有做法。'],
  ['計數器看得到 CPU 在算還是在等。'],
  ['profiler 看得到時間花在哪種通訊。'],
  ['這個專題的目標：記錄一次執行，指出該改哪個設定，再實際執行確認。'],
]" />

---
layout: textbook
chapter: Overview
class: adv ov
clicks: 4
---

# 報告內容：不改程式碼，改哪裡會變快

<ArchTable :head="['部分', '要回答的問題', '目前的結果']" hot :rows="[
  ['1 量測工具', '能不能記錄時間花在哪裡，又不影響程式', '記錄正確，執行時間多 0–21 %'],
  ['2 預測收益', '能不能算出改一個設定會快多少', '部分算得準，只測過刻意放慢的程式'],
  ['3 瓶頸分類', '能不能先判斷程式慢在哪一類', '正確率低於一律回答記憶體頻寬'],
  ['4 時間組成', '怎麼把計算與等待分開', '測試程式量得出來，正式規模還沒量'],
]" />

---
layout: section
number: 1
chapter: Part 1 · 量測工具
class: adv ov
question: 能不能記錄時間花在哪裡，又不影響程式？
---

# 量測工具

---
layout: figure
chapter: Part 1 · 架構
class: adv ov
clicks: 2
takeaway: 資料經三層函式庫到網卡（HCA），libibtrace 攔截呼叫，ibmon 行程負責存檔。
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

# 開 tracer 多花的時間，以及會不會影響結論

<ArchTable :head="['項目', '實測']" :at="[1, 1, 1, 2, 3]" hot :rows="[
  ['攔截：呼叫先進 tracer，再轉給 MPI', '每次 23 ns'],
  ['寫記錄：呼叫名稱、開始與結束時間', '每次 48 ns'],
  ['讀 CPU 計數器：分出計算與等待', '每次 99 ns'],
  ['整個程式多出的時間', '0–21 %'],
  ['開 tracer 時的變慢 ÷ 不開時的變慢', '中位數 1.02'],
]" />

::note::
<Note :notes="[
  ['程式本身不改，由 tracer 在每個 MPI 呼叫記錄。'],
  ['每個 MPI 呼叫多做的三件事。'],
  ['約多 120–275 ms，程式越短，比例越高。', '這列與下一列是較早的版本，在另一個叢集。'],
  ['故意放慢程式，開與不開 tracer 各量一次變慢多少。', '接近 1：不影響結論。例外：rank 離網卡較遠時是 0.79。'],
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

# 記錄的四種可能錯誤與檢查結果

<ArchTable :head="['要防止的錯誤', '檢查方法', '結果']" hot :rows="[
  ['漏記或重複記', '和程式自己計時的 MPI 呼叫比對', '每個呼叫剛好一筆'],
  ['時間對不上總和', 'MPI 內與 MPI 外的時間相加', '和總時間完全相等'],
  ['子行程的記錄算到父行程', '<code>fork</code> 之後重新取得行程編號', '記錄帶子行程自己的編號'],
  ['加速 tracer 後，寫出的名稱變了', '同一份輸入，比對加速前後寫出的名稱', '285 次寫入完全相同'],
]" />

---
layout: section
number: 2
chapter: Part 2 · 預測收益
class: adv ov
question: 有了記錄，能不能算出改一個設定會快多少？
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
  - title: 和不看程式的答法比
    text: [例：判斷 8 個程式慢在哪一類，工具答對 5 個。, 一律回答記憶體頻寬可答對 6 個，所以工具不合格。]
  - title: 寫出改過的規則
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
clicks: 6
---

# BT（Block Tri-diagonal solver）的計算與通訊

<p class="ov-goal">目的：模擬三維流體，沿 x、y、z 逐線求解，測試少量大訊息。</p>

<OvAppBT />

::note::
<Note :notes="[
  ['x 左右、y 上下、z 前後，切成 27 格。', '點的位置固定，每個點有 5 個未知數。', '9 個 rank 各負責 3 格。'],
  ['沿 x 的第 1 個時間：每個 rank 各算最左邊的一格。'],
  ['第 2 個時間：把算完的面送給右邊的格子。', '每個 rank 改算自己的另一格。'],
  ['第 3 個時間：每個 rank 算自己的最後一格。', '三個時間都沒有 rank 在等。'],
  ['沿 y 由上往下，9 個 rank 仍然一直在計算。'],
  ['沿 z 由前往後，送給下一層的同一格。', '三個方向都解完是一個時間步，訊息少而大。'],
  ['對照：每個 rank 負責一整列。', '沿 y 時每個時間只有 3 個 rank 在計算，其他 6 個在等。'],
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
  - title: 依主迴圈切段
    text: 主迴圈的每一圈當一段，各 rank 逐圈對齊。
  - title: 算每圈少花多少
    text: 例：有別的程式搶 CPU，就扣掉排隊等 CPU 的時間。
  - title: 取最慢的 rank
    text: 同一圈只看最慢的 rank，因為其他 rank 要等它。
  - title: 加總
    text: 所有圈加起來，再加上迴圈前後的部分。
---

# 預測的做法

::note::
這一部分在另一個叢集執行，每台有 8 張網卡。

測試的改變：移走搶 CPU 或佔用網卡的程式、把 rank 移回網卡旁、減少使用的網卡。

---
layout: figure
chapter: Part 2 · 結果
class: adv ov
clicks: 3
takeaway: |-
  前三組：有個只跑空迴圈的程式和 rank 1 搶同一個核心，把它移到隔壁核心。
  後兩組：每個 rank 原本用全部 8 張網卡，改成只用同一顆 CPU 旁的 4 張或 2 張。
---

# 預測得到的五組：都會變快，但都少估約 100–145 ms

<OvPredict :rows="[
  { label: 'MG · empty loop on rank 1\'s core', measured: 321.61, lo: 309.79, hi: 355.29, predicted: 220.21, status: 'ok' },
  { label: 'LU · empty loop on rank 1\'s core', measured: 1671.67, lo: 1648.25, hi: 1686.76, predicted: 1560.10, status: 'ok' },
  { label: 'BT · empty loop on rank 1\'s core', measured: 2139.97, lo: 2114.36, hi: 2166.47, predicted: 2029.71, status: 'ok' },
  { label: 'BT · 8 NICs to 4 on own socket', measured: 626.41, lo: 532.08, hi: 704.41, predicted: 501.49, status: 'ok' },
  { label: 'BT · 8 NICs to 2 on own socket', measured: 760.87, lo: 677.80, hi: 846.35, predicted: 615.84, status: 'ok' },
]" :min="0" :max="2400" :step="400" />

---
layout: figure
chapter: Part 2 · 結果
class: adv ov
clicks: 3
takeaway: |-
  前四組：8 張網卡改成只用同一顆 CPU 旁的 4 張或 2 張。MG 沒有預測值，LU 的模型程式出錯。
  後兩組：把 rank 1 移回網卡旁的 CPU、停止佔滿它網卡的傳輸程式。預測的方向或大小不對。
---

# 預測不出或預測錯的六組

<OvPredict :rows="[
  { label: 'MG · 8 NICs to 4 on own socket', measured: 371.50, lo: 324.06, hi: 403.35, predicted: null, status: 'none' },
  { label: 'MG · 8 NICs to 2 on own socket', measured: 468.78, lo: 421.22, hi: 521.10, predicted: null, status: 'none' },
  { label: 'LU · 8 NICs to 4 on own socket', measured: 404.01, lo: 379.48, hi: 474.21, predicted: null, status: 'error' },
  { label: 'LU · 8 NICs to 2 on own socket', measured: 548.90, lo: 529.36, hi: 613.29, predicted: null, status: 'error' },
  { label: 'LU · rank 1 on the far CPU', measured: -25.68, lo: -52.06, hi: -1.37, predicted: 9.14, status: 'ok' },
  { label: 'LU · other traffic on its NIC', measured: 6.03, lo: -18.76, hi: 47.07, predicted: 116.42, status: 'ok' },
]" :min="-100" :max="900" :step="100" />

---
layout: rows
chapter: Part 2 · 可信度
class: adv ov
items:
  - label: 瓶頸
    title: 是製造出來的
    text: 例如另外執行一個空迴圈來搶 CPU，不是程式自然遇到的。
  - label: 起點
    title: 不是預設
    text: 測試從 8 張網卡全用開始，但預設只用同一顆 CPU 旁的 2 張。
  - label: 範圍
    title: 3 個程式、1 個叢集
    text: NPB 的 MG、LU、BT，共 18 組，每次執行只有 1–2 秒。
  - label: 對照
    title: 不是現成工具
    text: 比較的是自己寫的兩條規則：只看網卡流量，或只看 profiler 的時間比例。
---

# 這個結果還不夠可信的原因

---
layout: statement
chapter: Part 2 · 教訓
class: adv ov
---

# 教訓：要從使用者真實的預設出發

預測只在部分情況準確，變慢的原因也是刻意放進去的。接下來用使用者原本的設定執行，先判斷程式慢在哪一類。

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
takeaway: 先判斷慢在哪一類，再挑該類可改的設定。實際執行兩批都比較快，才建議。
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
  ['記憶體位置', 'rank 被移到別的 NUMA node，常跨區讀記憶體，固定後較快', '平均分散、固定在目前的位置'],
  ['記憶體頻寬', '每台的 rank 數改變，計算時間就跟著變', '平均分散、rank 減半、節點減半'],
  ['網路', '通訊時間過半，而且網卡忙，或 rank 越多通訊越久', 'rank 減半、節點減半'],
  ['CPU', '計算時間過半，而且不屬於兩個記憶體類別', '只回報，不提改法'],
]" />

::note::
通訊時間看計算最久的 rank，其他 rank 的通訊時間包含等待。

---
layout: textbook
chapter: Part 3 · 結果
class: adv ov
clicks: 2
---

# 評估結果：分類正確率低於一律回答記憶體頻寬

<ArchCompare :min="0" :max="100" :base="0" :ticks="[50, 100]" tick-suffix=" %" :label-w="470"
  :series="[{ name: '工具的判斷', at: 1 }, { name: '一律回答記憶體頻寬', at: 2, color: 'muted' }]"
  :rows="[
    { label: '每台 8 個 NUMA node、16 rank', values: [62.5, 75], text: ['5 / 8', '6 / 8'] },
    { label: '每台 2 個 NUMA node、16 rank', values: [25, 50], text: ['1 / 4', '2 / 4'] },
    { label: '每台 8 個 NUMA node、96 rank', values: [50, null], text: ['1 / 2', ''] },
  ]" />

::note::
<Note :notes="[
  ['三種每台的配置，每個程式判斷一次。', '評估用另外選的程式，MG 只用在開發，不計分。'],
  ['5 / 8：8 個程式答對 5 個。'],
  ['不看程式，每次都回答記憶體頻寬，答對的反而較多。', '前兩種用第一版判斷規則。第三種用修正後的規則，只評了 2 個程式，沒有比較對象。'],
]" />

---
layout: figure
chapter: Part 3 · 原因
class: adv ov
clicks: 5
takeaway: CPU 常一邊計算一邊等記憶體，計數器只有總次數，看不出兩者何時同時發生。
---

# 分類不準的原因：計算與等記憶體會同時發生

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
  ['程式自己讀，和 <code>perf stat</code> 比', '常發生的事件差 ≤ 0.01 %'],
  ['讀遠端記憶體的比例', '全在本地約 0，全在遠端 1.00'],
  ['調整 CPU 頻率', '實測頻率和設定一致'],
  ['整顆 CPU 共用的計數器（uncore）', '權限不足，無法使用'],
  ['VTune（Intel 的分析工具）', '需要驅動程式或更高權限'],
  ['同時計數的事件', '加 8 個就要輪流計數，只能估計'],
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

# 已知答案的驗證：一邊計算一邊等待時，誤差較大

<ArchCompare :min="0.95" :max="1.1" :label-w="470"
  base-label="計數器 = 參考值" low-label="計數器偏低" high-label="計數器偏高"
  :rows="[
    { label: '只等記憶體，L1D 計數器', values: [0.9716], text: ['−2.8 %'], at: 1 },
    { label: '只等記憶體，L3 計數器', values: [0.9964], text: ['−0.3 %'], at: 1 },
    { label: '只計算', values: [0.9977], text: ['−0.2 %'], at: 1 },
    { label: '一邊算一邊等，重疊少', values: [1.0062], text: ['+0.6 %'], at: 2 },
    { label: '一邊算一邊等，重疊多', values: [1.0685], text: ['+6.9 %'], at: 2 },
  ]" />

::note::
<Note :notes="[
  ['參考值：同一程式的另一種量法，例如每步的時間。'],
  ['差最多 2.8 %。', '但只等記憶體的 6 項中，5 項超出事先訂的合格範圍。'],
  ['計算與等待大量重疊時，計數器多算 6.9 %。'],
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
takeaway: 舊讀法分兩次讀，中間被打斷就會算錯邊。新讀法同一刻讀，每次 99 ns，最大偏差 364 ns。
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
    text: 一邊計算一邊等記憶體的時間，要單獨列一類還是併入，還沒定。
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
| 量測工具 | 記錄正確 | 正式規模下讀計數器 |
| 預測收益 | 移走搶 CPU 的程式、BT 減少網卡 | 程式自然變慢的情況 |
| 分類 | — | 正確率低於一律回答記憶體頻寬 |
| 時間組成 | 只計算、MPI 內與 MPI 外 | 等記憶體、寫檔、多執行緒 |

---
layout: textbook
chapter: Summary · 回到問題
class: adv ov
clicks: 4
---

# 回到 MG：目前能回答的與不能回答的

<ArchTable :head="['問題', '目前的答案', '依據']" hot :rows="[
  ['哪種擺放較快', '平均分散，時間少 60.0 %', '實際執行'],
  ['能不能事先算出來', '沒有測過擺放的改變', '只測過搶 CPU、減少網卡等改變'],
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
    text: 一邊計算一邊等的時間單獨列出，找出等待最久的部分。
  - title: 提出候選
    text: 只在那一類裡提可以改的設定。
  - title: 實際執行
    text: 和原本的設定各執行多次，確認差距大於每次執行的變動。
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
