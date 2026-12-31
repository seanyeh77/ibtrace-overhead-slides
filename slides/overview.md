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
  ['共 4 台，每台 16 個 rank。', '把 rank 固定在核心上，每個 NUMA node 放 2 個。', '時間和同一個實驗的預設比。'],
  ['NIC 是網卡。', '14 個 rank 集中在同一區反而慢。慢的原因是集中，不是靠近網卡。', '只靠直覺選不出來，需要量測。'],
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

# 現有工具回答時間花在哪，不回答該改哪個設定

<p class="ov-goal">這個專題的目標：記錄程式執行一次的過程，指出該改哪個設定，再實際執行確認。</p>

<ArchTable :head="['做法', '回答的問題', '缺少的']" hot :rows="[
  ['硬體計數器（<code>perf</code>）', 'CPU 在算還是在等', '該改哪個設定'],
  ['MPI profiler', '每種通訊佔多少時間', '花這麼久的原因'],
  ['每種設定都跑一次', '哪個最快', '組合太多，每次佔整台機器'],
]" />

::note::
<Note :notes="[
  ['三種現有做法。'],
  ['計數器看得到 CPU 在算還是在等。'],
  ['profiler 看得到時間花在哪種通訊。'],
  ['結果最可靠，但程式與機器換了就要重跑。'],
]" />

---
layout: textbook
chapter: Overview
class: adv ov
clicks: 4
---

# 報告內容：不改程式碼，改哪裡會變快

<ArchTable :head="['部分', '要回答的問題', '結果', '接下來']" hot :rows="[
  ['1 量測工具', '每次通訊花多久', '記錄正確', '用記錄算改了會快多少'],
  ['2 預測收益', '改了會快多少', '18 組測試只有 3 組接近', '先判斷慢在哪一類'],
  ['3 瓶頸分類', '慢在哪一類', '分類不準，由改設定的結果回推並不可靠', '直接量計算與等記憶體'],
  ['4 時間組成', '通訊以外的時間花在哪', '自己寫的小程式上，部分驗證', '用在 MG，找出慢的原因'],
]" />

---
layout: section
number: 1
chapter: Part 1 · 量測工具
class: adv ov
from: 擺放會大幅改變 MG 的時間，但現有工具說不出該改哪個設定。
question: 能不能記錄每次通訊的時間，又不影響程式？
---

# 量測工具

---
layout: figure
chapter: Part 1 · 架構
class: adv ov
clicks: 2
takeaway: |-
  呼叫經 MPI、UCP、UCT、verbs 四層到網卡（HCA）。UCP 與 UCT 是傳輸函式庫 UCX 的上下兩層。
  libibtrace 攔截每一層的呼叫，每個 rank 各有一個 ibmon 負責存檔。
---

# ibtrace 的架構

<OvArch />

---
layout: textbook
chapter: Part 1 · 攔截
class: adv ov
clicks: 4
---

# 攔截的方法：同名函式先收到呼叫，前後各讀一次時鐘

<OvHook />

::note::
<Note :notes="[
  ['平常：程式呼叫 MPI_Send，系統依名稱找到 MPI 函式庫裡的函式。'],
  ['LD_PRELOAD 讓 libibtrace 先載入。', '它也有 MPI_Send，所以先被找到。程式不必修改或重新編譯。'],
  ['呼叫真正的函式，前後各讀一次時鐘。', 'PMPI_Send 是同一個函式的另一個名稱，MPI 標準規定要有。'],
  ['寫下名稱、開始時間、長度與參數，再回到程式。', '這是實際執行的一筆，由 rank 0 送出。'],
  ['MPI 與 UCP 用同名函式。', 'UCP 呼叫 UCT 靠指標，不靠名稱，所以把指標換成 libibtrace 的函式。verbs 的收送也是。'],
]" />

---
layout: textbook
chapter: Part 1 · 正確性
class: adv ov
clicks: 3
---

# 記錄正確：量到的等待和事先安排的相同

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
chapter: Part 1 · 代價
class: adv ov
clicks: 5
---

# 開 tracer 的代價：時間變長，但多數情況不改變結論

<OvCost />

::note::
<Note :notes="[
  ['程式本身不改，所以由 tracer 代替它記錄。'],
  ['攔截：呼叫先進 tracer，才知道程式何時呼叫 MPI。'],
  ['進出各讀一次 CPU 計數器，相減得到 MPI 內與 MPI 外各用多少。'],
  ['寫記錄：留下呼叫名稱、開始與結束時間，執行後才能分析。'],
  ['約多 120–275 ms，程式越短，比例越高。', '這裡與下一步是較早的版本，在另一個叢集。'],
  ['故意放慢程式，例如搶 CPU。開 tracer 時多花的時間是不開時的 1.02 倍。', '例外：rank 離網卡較遠時是 0.79 倍，網卡設定的影響也變小。'],
]" />

---
layout: section
number: 2
chapter: Part 2 · 預測收益
class: adv ov
from: 工具記錄得到每次 MPI 呼叫的時間。記錄正確，多數情況不改變結論。
question: 有了記錄，能不能算出改一個設定會快多少？
---

# 預測收益的嘗試

---
layout: figure
chapter: Part 2 · 想法
class: adv ov
clicks: 2
takeaway: 每次同步都要等最慢的 rank，只有讓最慢的 rank 變快，才會省到時間。
---

# 預測的想法：只有最慢的 rank 變快才省時間

<OvCritical />

---
layout: textbook
chapter: Part 2 · 做法
class: adv ov
clicks: 5
---

# 預測的做法：切成一圈一圈，逐圈計算再加總

<OvLoop />

::note::
<Note :notes="[
  ['一個 rank 的 MPI 呼叫，依時間排列。'],
  ['同一串呼叫一再出現，就是程式的主迴圈。', '從每一串的第一個呼叫切開。'],
  ['每個 rank 各自切，再用第幾圈對齊。', '圈數不同就對不齊，整段當成一圈。'],
  ['例：有別的程式搶 rank 1 的 CPU，扣掉它排隊等 CPU 的時間。'],
  ['其他 rank 要等最慢的，所以每圈只比最慢的前後差多少。', '長條不含等其他 rank 的時間。第 3 圈最慢的是 rank 2，沒有省到。'],
  ['每圈省下的加總，再加上迴圈前後省下的部分。', '換網卡設定時，另外重播同樣的通訊來量差多少。'],
]" />

---
layout: textbook
chapter: Part 2 · 驗證
class: adv ov
clicks: 3
---

# 驗證預測的方法：故意放慢程式，再移走原因

<OvTest />

::note::
<Note :notes="[
  ['真實的程式慢在哪裡並不知道，無法判斷預測對不對。', '所以自己放一個原因：另一個程式只跑空迴圈，和 rank 1 搶同一個核心。'],
  ['把空迴圈移到隔壁核心，再執行一次。'],
  ['兩次相差的時間就是正確答案。', '每種狀態執行 10 次，取中位數。'],
  ['模型只看 A 的記錄，算出能省多少，再和正確答案比。', '同樣的方法用在 NPB 的三個程式：MG、LU、BT。這一部分在另一個叢集執行。'],
]" />

---
layout: figure
chapter: Part 2 · 驗證
class: adv ov
clicks: 3
takeaway: |-
  前三組：有個只跑空迴圈的程式和 rank 1 搶同一個核心，把它移到隔壁核心。
  後兩組：這個叢集每台有 8 張網卡，4 張在另一顆 CPU 旁。改成只用同一顆 CPU 旁的 4 張或 2 張（預設）。
---

# 驗證結果：18 組中五組預測到變快，都比實測少約 100–145 ms

<OvPredict :rows="[
  { label: 'MG · move empty loop off rank 1', measured: 321.61, lo: 309.79, hi: 355.29, predicted: 220.21, status: 'ok' },
  { label: 'LU · move empty loop off rank 1', measured: 1671.67, lo: 1648.25, hi: 1686.76, predicted: 1560.10, status: 'ok' },
  { label: 'BT · move empty loop off rank 1', measured: 2139.97, lo: 2114.36, hi: 2166.47, predicted: 2029.71, status: 'ok' },
  { label: 'BT · 8 NICs to 4 on own socket', measured: 626.41, lo: 532.08, hi: 704.41, predicted: 501.49, status: 'ok' },
  { label: 'BT · 8 NICs to 2 on own socket', measured: 760.87, lo: 677.80, hi: 846.35, predicted: 615.84, status: 'ok' },
]" :min="0" :max="2400" :step="400" />

---
layout: textbook
chapter: Part 2 · 驗證
class: adv ov
clicks: 2
---

# 少估的原因：搶 CPU 時是模型漏算，網卡還分不清

<ArchTable :head="['改變', '實測，不開 tracer', '實測，開 tracer', '預測']" :num="[1, 2, 3]" :at="[1, 1, 1, 2, 2]" :rows="[
  ['MG 移走空迴圈', '322 ms', '316 ms', '220 ms'],
  ['LU 移走空迴圈', '1672 ms', '1719 ms', '1560 ms'],
  ['BT 移走空迴圈', '2140 ms', '2154 ms', '2030 ms'],
  ['BT 改用 4 張網卡', '626 ms', '364 ms', '501 ms'],
  ['BT 改用 2 張網卡', '761 ms', '565 ms', '616 ms'],
]" />

::note::
<Note :notes="[
  ['每一格是省下的時間。先看是不是 tracer 造成少估。'],
  ['搶 CPU 三組：開不開 tracer 差不多，所以是模型漏算。', '模型只算排隊等 CPU 的時間。其餘可能是快取被另一個程式佔用，沒有量過。'],
  ['網卡兩組：開 tracer 後省下的時間少了 196–262 ms。', 'tracer 本身改變了結果，所以這兩組還不能算驗證成功。'],
]" />

---
layout: figure
chapter: Part 2 · 驗證
class: adv ov
clicks: 3
takeaway: |-
  前四組：8 張網卡改成只用同一顆 CPU 旁的 4 張或 2 張。MG 的主迴圈對不齊，LU 的模型程式中途出錯。
  後兩組：rank 1 移回網卡旁、停止佔滿網卡的傳輸。其餘 7 組是同類改變與對照，實測沒有明顯差異。
---

# 驗證結果：六組沒有預測值或預測錯，其餘七組沒有變化

<OvPredict :rows="[
  { label: 'MG · 8 NICs to 4 on own socket', measured: 371.50, lo: 324.06, hi: 403.35, predicted: null, status: 'none' },
  { label: 'MG · 8 NICs to 2 on own socket', measured: 468.78, lo: 421.22, hi: 521.10, predicted: null, status: 'none' },
  { label: 'LU · 8 NICs to 4 on own socket', measured: 404.01, lo: 379.48, hi: 474.21, predicted: null, status: 'error' },
  { label: 'LU · 8 NICs to 2 on own socket', measured: 548.90, lo: 529.36, hi: 613.29, predicted: null, status: 'error' },
  { label: 'LU · move rank 1 near its NIC', measured: -25.68, lo: -52.06, hi: -1.37, predicted: 9.14, status: 'ok' },
  { label: 'LU · stop other NIC traffic', measured: 6.03, lo: -18.76, hi: 47.07, predicted: 116.42, status: 'ok' },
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
    text: NPB 的 MG、LU、BT，共 18 組，每次執行只有 1–5 秒。
  - label: 對照
    title: 不是現成工具
    text: 比較的是自己寫的兩條規則：只看網卡流量，或只看 profiler 的時間比例。
---

# 預測還不能用在真實程式的原因

---
layout: section
number: 3
chapter: Part 3 · 真實預設
class: adv ov
from: 18 組改變中，只有移走搶 CPU 的 3 組接近，仍少估 5–32 %，還不能事先算出會快多少。
question: 能不能先判斷程式慢在哪一類？
---

# 從真實預設出發的診斷

---
layout: textbook
chapter: Part 3 · 真實預設
class: adv ov
clicks: 4
---

# 使用者的預設下，五個程式都受擺放影響

<AdvStakes fix-label="平均分散到 8 個 NUMA node" crowd-label="集中在網卡旁（ibtrace 舊版的建議）" why="試過 7 種擺放，「平均分散」在這五個程式都是最好或打平，但不知道原因" then="先找出慢在哪一類，才知道換程式或機器時是否仍適用" cond="allreduce、alltoall 只做通訊；每台 16 rank、1 張網卡" time-words />

---
layout: figure
chapter: Part 3 · advise
class: adv ov
clicks: 4
takeaway: 先判斷慢在哪一類，再挑該類可改的設定。實際執行兩批都比較快，才建議。
---

# ibtrace 的建議功能 advise：先分類，驗證後才建議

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
  ['記憶體頻寬', '總 rank 數不變，每台放較多時計算就變慢', '平均分散、rank 減半、節點減半'],
  ['網路', '通訊時間過半，而且網卡忙，或 rank 越多通訊越久', 'rank 減半、節點減半'],
  ['CPU', '計算時間過半，而且不屬於兩個記憶體類別', '只回報，不提改法'],
]" />

::note::
通訊時間看計算最久的 rank，其他 rank 的通訊時間包含等它。

計算時間是 MPI 以外的全部時間，包含等記憶體。

---
layout: textbook
chapter: Part 3 · 評估
class: adv ov
clicks: 4
---

# 分類的正確答案：刻意增加負擔，看程式變慢多少

<ArchTable :head="['刻意增加的負擔', '程式明顯變慢時的答案']" hot :rows="[
  ['用空著的核心大量讀寫記憶體', '記憶體頻寬'],
  ['在機器之間大量傳資料', '網路'],
  ['把程式的記憶體放到另一顆 CPU 旁', '記憶體位置'],
  ['以上都沒有明顯變慢', 'CPU'],
]" />

::note::
<Note :notes="[
  ['怕什麼，就是慢在哪一類。這個答案不使用工具的判斷。', '對照程式在同樣負擔下也會變慢，先扣掉。'],
  ['例：miniFE 多花 192.9 %，答案包含記憶體頻寬。'],
  ['例：GROMACS 多花 25.3 %，答案是網路。'],
  ['一個程式可以有兩個答案，工具答中其中一個就算對。'],
  ['前三種都試過，都沒有明顯變慢，才算 CPU。'],
]" />

---
layout: textbook
chapter: Part 3 · 結果
class: adv ov
clicks: 2
---

# 評估結果：分類沒有贏過一律回答記憶體頻寬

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
  ['不看程式，每次都回答記憶體頻寬，答對的反而較多。', '第三種用修正後的規則，只評了 2 個程式，沒有比較。', '工具建議的設定也沒有比固定規則（例如平均分散）快。'],
]" />

---
layout: textbook
chapter: Part 3 · 原因
class: adv ov
clicks: 5
---

# 分類不準的原因：判斷依據常指向錯的類別

<ArchTable :head="['程式', '工具的判斷', '正確答案', '判錯的原因']" hot :rows="[
  ['EP（8）', '無法判定', 'CPU', '改每台 rank 數的結果變動太大'],
  ['LAMMPS（8）', '無法判定', '記憶體頻寬', '改每台 rank 數的結果變動太大'],
  ['GROMACS（8、2）', 'CPU', '網路', '通訊只占約 9 %，但對網路很敏感'],
  ['miniFE（2）', '記憶體位置', '記憶體頻寬', '固定 rank 就會變快，誤認為記憶體太遠'],
  ['LAMMPS（2）', '記憶體頻寬', 'CPU', '對照程式也變慢，正確答案存疑'],
]" />

<p class="after">括號內是每台的 NUMA node 數，每台 16 個 rank。</p>

---
layout: textbook
chapter: Part 3 · 原因
class: adv ov
clicks: 3
---

# MG 也說不出原因：遠端記憶體只解釋一小部分

<ArchCompare mode="bar" :min="0" :max="40" :base="0" :label-w="420"
  :series="[{ name: '', at: 1 }]"
  :rows="[
    { label: 'spread, measured', values: [15.9694], text: ['16.0 s'], at: 1, hot: [1] },
    { label: 'spread + remote memory, estimated', values: [17.9651], text: ['18.0 s'], at: 2, hot: [2] },
    { label: 'default, measured', values: [36.442], text: ['36.4 s'], at: 3, hot: [3] },
  ]" />

::note::
<Note :notes="[
  ['MG 重複 600 圈，各執行 10 次取中位數。', '前面的 60.0 % 是另一次實驗，重複 20 圈。'],
  ['平均分散：資料都在 rank 自己的 NUMA node。'],
  ['預設下 47 % 的資料在別的 NUMA node。', '用實測的跨區代價估計，時間只多 12.5 %。'],
  ['實際多出 20.5 s，其中約 2.0 s 來自遠端記憶體。', '其餘的原因還分不出來，要先量出時間組成。'],
]" />

---
layout: section
number: 4
chapter: Part 4 · 時間組成
class: adv ov
from: 由改設定後的快慢回推，常指向錯的類別。MG 變慢的原因也還不知道。
question: MPI 以外的時間，怎麼分成計算與等記憶體？
---

# 回頭把量測做準

---
layout: figure
chapter: Part 4 · 困難
class: adv ov
clicks: 5
takeaway: 分別量計算與等記憶體的總時間，看不出重疊多少。所以分成三種：只計算、一邊計算一邊等、只等記憶體。
---

# 分開的困難：計算與等記憶體會同時發生

<OvOverlap />

---
layout: textbook
chapter: Part 4 · 方法
class: adv ov
clicks: 3
---

# 分開的方法：用三個計數器相減，得到三種時間

<ArchTable :head="['時間', '算法', '逐一讀記憶體', '讀寫大陣列', '純計算']" :num="[2, 3, 4]" hot :rows="[
  ['只等記憶體', '停住', '95.2 %', '43.0 %', '0.0 %'],
  ['一邊計算一邊等', '未到 − 停住', '0.3 %', '39.4 %', '0.0 %'],
  ['只計算', '總週期 − 未到', '4.5 %', '17.6 %', '100.0 %'],
]" />

<p class="after">未到：資料不在 L1 快取、還沒送到的週期。停住：其中 CPU 沒有事可做的週期。</p>

::note::
<Note :notes="[
  ['在三個自己寫的小程式上實測。', 'MPI 內的時間另外由 tracer 記錄的進出時刻切出。'],
  ['逐一讀：下一個位址要等上一筆資料，所以幾乎都在等。'],
  ['讀寫大陣列：有近四成時間重疊。'],
  ['純計算：不讀記憶體，全部是計算。'],
]" />

---
layout: textbook
chapter: Part 4 · 讀法
class: adv ov
clicks: 4
---

# 讀的位置：進出 MPI 時各讀一次

<SegTimeline plain />

::note::
<Note :notes="[
  '一個 rank 的一段時間：MPI 外與 MPI 內交替。',
  '每次進入與離開 MPI，各讀一次整組計數器。',
  '兩次讀數相減，加到 MPI 外或 MPI 內。',
  '有記錄的 MPI 呼叫結束時，兩個總和各寫成一筆。',
  '圖中的數字是改良讀法之前的實測值。',
]" />

---
layout: figure
chapter: Part 4 · 讀法
class: adv ov
clicks: 3
takeaway: 舊讀法分兩次讀，中間被打斷就會算錯邊。新讀法同一刻讀，最大偏差降到 364 ns。新舊的計時定義不同。
---

# 讀的時機：時鐘與計數器在同一刻讀

<OvSample />

---
layout: textbook
chapter: Part 4 · 驗證
class: adv ov
clicks: 2
---

# 計數器的準確度：一邊計算一邊等待時，誤差較大

<ArchCompare :min="0.95" :max="1.1" :label-w="470"
  base-label="計數器 = 參考值" low-label="計數器偏低" high-label="計數器偏高"
  :rows="[
    { label: '只等記憶體，資料不在 L1 快取', values: [0.9716], text: ['−2.8 %'], at: 1 },
    { label: '只等記憶體，資料不在 L3 快取', values: [0.9964], text: ['−0.3 %'], at: 1 },
    { label: '只計算', values: [0.9977], text: ['−0.2 %'], at: 1 },
    { label: '一邊算一邊等，重疊少', values: [1.0062], text: ['+0.6 %'], at: 2 },
    { label: '一邊算一邊等，重疊多', values: [1.0685], text: ['+6.9 %'], at: 2 },
  ]" />

::note::
<Note :notes="[
  ['比的是計數器算出的時間長度。', '參考值只用計時得到，例如讀一次記憶體要多久。'],
  ['差最多 2.8 %。只等記憶體測了 6 項，圖中是 2 項。', '6 項中 5 項的差大於重複執行的變動，不算通過。'],
  ['計算與等待大量重疊時，計數器多算 6.9 %。'],
]" />

---
layout: rows
chapter: Part 4 · 限制
class: adv ov
items:
  - label: 定義
    title: 重疊的時間算給誰
    text: 先單獨列一類。改善記憶體後這段能省多少，還沒有方法算。
  - label: Disk
    title: 還沒攔截 I/O
    text: 寫檔的時間混在其他類別裡，分不出來。
  - label: 執行緒
    title: 其他執行緒量不到
    text: OpenMP 這類程式，只有呼叫 MPI 的執行緒有計數器。
  - label: 占比
    title: 時間短不代表影響小
    text: GROMACS 的通訊只占約 9 %，網路負擔下卻多花 25.3 %。只看時間組成可能漏掉。
  - label: 規模
    title: 只測過 2 個 rank
    text: 整台 112 個 rank 同時讀計數器，還沒測過。
---

# 用在 MG 之前還沒解決的問題

---
layout: textbook
chapter: Summary · 總整
class: adv ov
---

# 已驗證與未驗證

| 部分 | 已驗證 | 未驗證或不成立 |
| --- | --- | --- |
| 量測工具 | MPI 呼叫的時間 | 整台 112 個 rank 時讀計數器 |
| 預測收益 | 移走搶 CPU 的程式，少估 5–32 % | 減少網卡、程式自然變慢的情況 |
| 分類 | — | 沒有贏過一律回答記憶體頻寬 |
| 時間組成 | 只計算、MPI 內與 MPI 外 | 等記憶體、重疊的時間、寫檔、多執行緒 |

---
layout: textbook
chapter: Summary · 回到問題
class: adv ov
clicks: 4
---

# 回到 MG：目前能回答的與不能回答的

<ArchTable :head="['問題', '目前的答案', '依據']" hot :rows="[
  ['哪種擺放較快', '平均分散，時間少 60.0 %', '實際執行'],
  ['能不能事先算出來', '不能，沒有測過平均分散', '測的是移走搶 CPU 的程式、減少網卡等'],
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
    text: 量 MG 的只計算、一邊計算一邊等、只等記憶體、MPI 內各多久。
  - title: 提出候選
    text: 從等記憶體或 MPI 內較久的一項，提出可以改的設定，只當作起點。
  - title: 實際執行
    text: 和原本的設定各執行多次，確認差距大於每次執行的變動。
  - title: 確認原因
    text: 改完再量一次，省下的時間要來自預期的那一類。
---

# 下一步：先量時間組成，再回答改哪裡會變快

---
layout: end
chapter: Summary
class: adv ov
next: 量出 MG 的時間組成，再回答改哪裡會變快
---

# Q&A

---
layout: section
number: 附
chapter: Appendix
class: adv ov
---

# 實作與評估的細節

---
layout: figure
chapter: Appendix · MPI 層
class: adv ov
clicks: 2
takeaway: MPI 是 rank 交換資料的介面。C 與 Fortran 的呼叫路徑不同，兩條都攔截，記錄才完整。
---

# MPI 層：C 與 Fortran 兩條攔截路徑

<MpiPaths />

---
layout: textbook
chapter: Appendix · 正確性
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
layout: rows
chapter: Appendix · 評估方法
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

# 分類的評估方法：先定規則，再執行

---
layout: textbook
chapter: Appendix · 程式
class: adv ov
clicks: 4
---

# LU（Lower-Upper Gauss-Seidel solver）的計算與通訊

<p class="ov-goal">目的：模擬三維流體，依固定順序逐點更新，測試大量小訊息。</p>

<OvAppLU />

::note::
<Note :notes="[
  ['驗證用的第二個程式，和 MG 同樣出自 NPB。', '網格的一個切面，分給 16 個 rank。'],
  ['更新一個點，要用左邊與上面剛算好的新值。', '這兩個點可能在隔壁的 rank，要等它送來。'],
  ['從左上角開始。一個 rank 算完，才把邊界送給右邊與下面。', '號碼相同的點同時算。'],
  ['再從右下角反方向掃一次。'],
  ['每則訊息只有 40 bytes，訊息數量很多。'],
]" />

---
layout: textbook
chapter: Appendix · 程式
class: adv ov
clicks: 6
---

# BT（Block Tri-diagonal solver）的計算與通訊

<p class="ov-goal">目的：模擬三維流體，沿 x、y、z 逐線求解，測試少量大訊息。</p>

<OvAppBT />

::note::
<Note :notes="[
  ['x 左右、y 上下、z 前後，切成 27 格。', '點的位置固定，每個點有 5 個未知數。'],
  ['每個 rank 固定負責 3 格，每層一格。', '規則：往後一層，就往右、往上各一格，超出邊界從另一側接回。'],
  ['第 1 個時間：最左邊的 9 格，剛好屬於 9 個不同的 rank。'],
  ['第 2 個時間：算完的面送給右邊的格子。', '每個 rank 改算自己在中間那行的格子。'],
  ['第 3 個時間：每個 rank 算自己的最後一格。', '三個時間都沒有 rank 在等。'],
  ['x 解完換 y：由上往下，9 個 rank 仍然一直在計算。'],
  ['最後是 z：由前往後。', 'x、y、z 各解一次是一個時間步，訊息少而大。'],
]" />

---
layout: textbook
chapter: Appendix · 程式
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
  ['實測用 64 個 rank，每次 4 MB，重複 200 次。'],
]" />

---
layout: textbook
chapter: Appendix · 程式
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
  ['實測用 64 個 rank，每次 1 MiB，重複 200 次。'],
]" />

---
layout: textbook
chapter: Appendix · 計數器
class: adv ov
clicks: 2
---

# 這個叢集上能用與不能用的量測方法

<ArchTable :head="['項目', '結果']" :at="[1, 1, 1, 2, 2, 2]" :rows="[
  ['程式自己讀，和 <code>perf stat</code> 比', '常發生的事件差 ≤ 0.01 %'],
  ['讀遠端記憶體的比例', '全在本地約 0，全在遠端 1.00'],
  ['調整 CPU 頻率', '實測頻率和設定一致'],
  ['整顆 CPU 共用的計數器（uncore）', '權限不足，無法使用'],
  ['VTune（Intel 的分析工具）', '需要驅動程式或更高權限'],
  ['同時計數的事件', '除了基本事件，再加 8 個就要輪流計數'],
]" />

::note::
<Note :notes="[
  ['一般使用者權限下的測試。'],
  ['前三項能用。'],
  ['後三項不能用，或有限制。'],
]" />
