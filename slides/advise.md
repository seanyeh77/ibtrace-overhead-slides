---
theme: none
title: ibtrace · advise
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
class: adv
subtitle: 依瓶頸分類提出參數，驗證後才建議：分類與建議的設計
---

# ibtrace advise

---
layout: objectives
chapter: Overview
class: adv
---

# 報告內容

1. 動機：前一個實驗的兩個發現
2. 分類：共同的量、四個類別與實際算式
3. 建議：候選、警告、驗證與確認
4. 實例：miniFE 從頭走一遍
5. 評估：逐程式的證據與結果

---
layout: textbook
chapter: Motivation · 前一個實驗
class: adv
---

# 前一個實驗的兩個發現

<div class="fd-wrap">
<p class="fd-setup">4 台、每台 16 rank，預設不綁核。固定規則：用 <code>map_ldom</code> 把 rank 平均分到 8 個 node。</p>

<div class="fd good">
<div class="fd-title"><span class="fd-tag">發現 1</span>固定規則很接近最好</div>
<p>分散到 8 個 node 比預設不綁核<b>快 3.4–60.0 %</b>，比綁在原地好或打平。</p>
<div class="fd-range"><span>0 %</span><div class="fd-track"><i style="left: 4.86%; width: 80.86%"></i></div><span>70 %</span></div>
<p class="fd-so"><span>所以</span>先判斷類別，只提那一類的修法</p>
</div>

<div class="fd bad">
<div class="fd-title"><span class="fd-tag">發現 2</span>沒驗證的建議有害</div>
<p>擠到網卡旁比預設不綁核<b>慢 5.0–65.4 %</b>，<code>--cpu-bind=cores</code> 比綁在原地差 1.5–64.9 %。</p>
<div class="fd-range"><span>0 %</span><div class="fd-track"><i style="left: 7.14%; width: 86.29%"></i></div><span>70 %</span></div>
<p class="fd-so"><span>所以</span>實際跑過、確認比較快才建議</p>
</div>
</div>

---
layout: figure
chapter: Design · advise
class: adv
clicks: 4
takeaway: Classify 分類、Candidates 候選、Probe runs 探測執行、A/B + confirm 驗證與確認
---

# advise - 先分類，再驗證後才建議

<AdvFlow />

---
layout: figure
chapter: Classify · 共同的量
class: adv
clicks: 2
takeaway: 示意圖。segment 區段、skip 跳過的啟動、comm share 通訊時間比例、critical rank 關鍵 rank
---

# 共同的量 - 關鍵 rank 的通訊時間比例

<AdvRank />

---
layout: textbook
chapter: Classify · 通訊時間比例
class: adv
---

# 通訊時間比例 - 怎麼算

| 項目 | 規則 |
| --- | --- |
| 哪個執行緒 | 送最多 `ucp_tag_send_nbx` 的主執行緒 |
| 算進去的時間 | 最上層的 UCX、verbs 呼叫，裁到區段內 |
| 閒置 progress | 折進下一筆 `ucp_worker_progress`，<br>只算一定落在區段內的部分 |
| 結果 | 嚴格的下界，位置不確定的時間不算 |
| 每個 rank 都要量到 | 少一個就量不到，因為關鍵 rank 可能就是它 |

::note::
包含同機共享記憶體的複製與等其他 rank 的時間。

區段內完全沒有呼叫的 rank，通訊時間記為 0，例如 EP。

---
layout: textbook
chapter: Classify · 四個類別
class: adv
---

# 四個類別與觸發條件

| 類別 | 觸發條件 | 候選 |
| --- | --- | --- |
| 記憶體位置 | 換過 node，綁在原地快，遠端頁多 | `map_ldom`、綁在原地 |
| 記憶體頻寬 | 每台 rank 數改變時，計算時間變化 | `map_ldom`、rank 減半、節點減半 |
| 網路 | 通訊過半，網卡忙或通訊隨 rank 增加 | rank 減半、節點減半 |
| CPU | 計算過半，兩個記憶體類別都沒觸發 | 只回報 |

::note::
都沒觸發：無法判定，不提候選。

多類觸發時，兩個記憶體類別中探測收益大的排第一，再來是網路、CPU。

只用第一個類別的候選。

---
layout: textbook
chapter: Classify · 記憶體位置
class: adv
---

# 記憶體位置 - 三個條件都要成立

| 條件 | 門檻 | 理由 |
| --- | --- | --- |
| 前提 | 有 rank 沒綁，啟動後換過 node | 換 node 後，先前的頁就在遠端 |
| 探測 | 綁在原地比不綁快，下界 > 3 % | 程式要真的有反應 |
| 遠端頁 | 工具量的遠端頁比例 ≥ 7.5 % | 7.5 % × 40 % ＝ 3 % |

::note::
40 %：叢集實測的跨 socket 讀取變慢。

探測過了但遠端頁不夠：綁核照樣列為候選，不當分類證據。

---
layout: figure
chapter: Classify · 記憶體頻寬
class: adv
clicks: 2
takeaway: hosts 節點、C 計算時間、comm share 通訊時間比例、gain 收益
---

# 記憶體頻寬 - 只看探測

<AdvBwProbe />

---
layout: textbook
chapter: Classify · 記憶體頻寬
class: adv
---

# 頻寬探測 - 實際的算式

| 步驟 | 算式 |
| --- | --- |
| 計算時間 | C ＝ T × (1 − c) |
| 對數差 | d ＝ 平均 ln T多 − 平均 ln T少 ＋ ln((1 − c多) ÷ (1 − c少)) |
| 區間 | d ± t × se，自由度用 Welch 的公式 |
| 收益 | 1 − e^(−d)，區間是 1 − e^(−(d ∓ h)) |
| 四種組合 | c多、c少各取 3 次 traced run 的最小與最大 |

::note::
T：不開 tracer 的牆鐘，每組 10 次以上。

c：關鍵 rank 的通訊比例。

多、少：每台 rank 較多、較少的設定。

h ＝ t × se，t 是 95 % 的 t 分位數。

---
layout: textbook
chapter: Classify · 網路
class: adv
---

# 網路 - 通訊過半，再加一個證據

| 條件 | 門檻 | 理由 |
| --- | --- | --- |
| 通訊比例 | 關鍵 rank ≥ 50 % | 主要＝超過一半 |
| 網卡忙碌 | 最忙主機的連結忙碌 ≥ 50 % | 位元組 ÷ 線速 ÷ 區段 |
| 擴展探測 | 總 rank 數增加，通訊比例上升 > 3 % | 評估的解析度 |

::note::
第一項必要，後兩項成立一項即可。

網卡：每台取一個 rank 的計數器，較忙方向的位元組 × 8 ÷ (線速 × 區段)。

線速從 sysfs 讀，這裡是 200 Gb/s。

---
layout: figure
chapter: Classify · 三種結果
class: adv
clicks: 3
takeaway: Triggered 觸發、Not triggered 沒觸發、Not measurable 量不到、gain 收益、示意圖
---

# 三種結果 - 由 95 % 區間和 3 % 決定

<AdvTri />

---
layout: textbook
chapter: Classify · CPU
class: adv
---

# CPU 與無法判定 - 剩餘類別

| 情況 | 結果 |
| --- | --- |
| 關鍵 rank 的計算 ≤ 50 % | CPU 沒觸發 |
| 有記憶體類別觸發 | 不判 CPU |
| 有記憶體類別量不到 | CPU 量不到 |
| 計算 > 50 %，兩個記憶體類別都沒觸發 | CPU |
| 四類都沒有觸發 | 無法判定，不提候選 |

::note::
計算：關鍵 rank 在通訊以外的時間比例。

trace 分不出計算與等記憶體，所以先排除記憶體類別。

---
layout: rows
chapter: Classify · 門檻
class: adv
items:
  - label: 定義
    title: 主要＝過半
    text: 網路與 CPU 的 50 %：時間主要花在那裡。
  - label: 解析度
    title: 3 %
    text: 所有探測的 3 %：評估本身判定「有空間」的門檻。
  - label: 實測
    title: 遠端懲罰 40 %
    text: 叢集量到的跨 socket 讀取變慢。
  - label: 紀錄
    title: 不在資料上調
    text: 改任何值都升版本，看過結果才改的要寫明。
---

# 門檻怎麼定

::note::
目前用的是修正後的規則。

修正後的規則是看過第一輪評估的結果後改的，改了規則，沒有改任何既有的值。

---
layout: textbook
chapter: Suggest · 候選
class: adv
---

# 候選 - 只在工具的類別裡提

| 條件 | 規則 |
| --- | --- |
| 數量 | 最多 3 組 |
| 來源 | 一定在事先凍結的掃描清單裡 |
| 總 rank 數 | 減半後要符合程式限制，例如 MG 要 2 的次方 |
| 每台減半 | 每台 rank 數一致，而且是偶數 |
| 節點減半 | 節點數是偶數 |
| `map_ldom` | 每台 NUMA node 數相同，而且大於 1 |

::note::
候選只附預期方向，不附收益估計。

前一個實驗的收益估計只有實測的 0.001–0.0024 倍。

---
layout: textbook
chapter: Suggest · 警告
class: adv
---

# 警告清單 - 只提醒，不主動建議

| 設定 | 前一個實驗的結果 |
| --- | --- |
| `--cpu-bind=cores` | 不比不綁差，但比綁在原地差 |
| 擠到網卡旁 | 有害，離網卡遠近本身沒有效果 |
| 關閉同機共享記憶體 | allreduce 有害 |
| rendezvous 門檻 | 1 KB 無效，2 MB 有害 |
| glibc 記憶體門檻 | 預設下沒有出現重複登記 |

::note::
UCX 參數第一版只當警告。

---
layout: textbook
chapter: Suggest · 驗證
class: adv
---

# 驗證 - 同一組節點上的 A/B

| 項目 | 做法 |
| --- | --- |
| 基準 | 使用者目前的設定 |
| 次數 | 依變異算檢定力，每組 10–48 次，不中途加 |
| 執行 | 同一個 job、同一組節點，交錯並隨機排序 |
| 時間 | 不開 tracer 的牆鐘 |
| 判定 | log 時間的 Welch t 檢定，Holm 校正，收益 > 3 % |

::note::
每次執行都檢查綁核有沒有生效，沒生效就停。

---
layout: rows
chapter: Suggest · 確認
class: adv
items:
  - label: 第 1 批
    title: 驗證
    text: 候選和基準比，挑出通過 Holm 的。
  - label: 第 2 批
    title: 確認
    text: 被選中的候選在新的執行上再比一次，通過才是建議。
  - label: 第 3 批
    title: 獨立重跑
    text: 再跑一次，只用來算建議有沒有害。
---

# 確認 - 換一批新的執行再比一次

::note::
沒通過確認：回報「未確認」，維持現狀。

改節點數的候選，同時回報時間與核心小時。

---
layout: figure
chapter: Evaluation · 方法
class: adv
clicks: 3
takeaway: Stressor 加壓程式、Control programs 對照程式、sensitivity 敏感度、CI 信賴區間
---

# 評估 - 正確答案用加壓實驗量

<AdvStress />

---
layout: textbook
chapter: Evaluation · 情境
class: adv
---

# 四個情境

| 名稱 | 每台 NUMA node | 每台 rank | 基準設定 | 程式 |
| --- | ---: | ---: | --- | ---: |
| 試點 | 8 個 | 16 個 | 固定規則 | 8 個 |
| 塞滿節點 | 8 個 | 96 個 | 預設不綁 | 5 個 |
| 雙 NUMA 節點 | 2 個 | 16 個 | 預設不綁 | 7 個 |
| 已綁錯核 | 8 個 | 16 個 | `--cpu-bind=cores` | 8 個 |

::note::
每個情境用 4 台。

固定規則：`map_ldom` 平均分散到每個 NUMA node。

已綁錯核在停下前沒有跑。

---
layout: textbook
chapter: Example · miniFE
class: adv
---

# 實例 miniFE - 四個類別的判斷

| 類別 | 證據 | 結果 |
| --- | --- | --- |
| 記憶體位置 | 188 個 rank 換過 node，遠端頁 49.1 %，綁在原地 −2.8 % | 沒觸發 |
| 記憶體頻寬 | 8 台 × 48 的計算時間比 4 台 × 96 少約 29.8 % | 觸發 |
| 網路 | 關鍵 rank 通訊 0.7 %，連結忙碌 0.1 % | 沒觸發 |
| CPU | 計算 99.3 %，但有頻寬的證據 | 不判 |

<p class="after">塞滿節點：384 rank，4 台 × 96，預設不綁，區段跳過 13 s、取 16 s。綁在原地的區間 −4.0 到 −1.6 %。工具判斷：記憶體頻寬。</p>

---
layout: textbook
chapter: Example · miniFE
class: adv
---

# 實例 miniFE - 頻寬探測的四種組合

<div class="plain">

| 每台 96 的 c | 每台 48 的 c | 收益 | 95 % 區間 |
| ---: | ---: | ---: | ---: |
| 0.63 % | 0.28 % | +29.8 % | +28.3 到 +31.3 % |
| 0.63 % | 0.38 % | +29.9 % | +28.4 到 +31.4 % |
| 0.77 % | 0.28 % | +29.7 % | +28.2 到 +31.2 % |
| 0.77 % | 0.38 % | +29.8 % | +28.3 到 +31.3 % |

</div>

::note::
c：關鍵 rank 的通訊比例，各 3 次 traced run 的最小與最大。

牆鐘中位數：4 台 × 96 是 49.2 s，8 台 × 48 是 34.6 s，各 10 次。

四種的下界都高於 3 %，所以觸發。

---
layout: textbook
chapter: Example · miniFE
class: adv
---

# 實例 miniFE - 提出的候選

| 候選 | 指令 | 為什麼提 |
| --- | --- | --- |
| `map_ldom` 平均分配 | `--cpu-bind=map_ldom:0,...,7` | 最擠的 node 14 個 rank，平均只該有 12 個 |
| 每台 rank 減半 | `-N 4 --ntasks-per-node=48` | 頻寬類的候選 |
| 節點數減半 | `-N 2 --ntasks-per-node=96` | 頻寬類的候選 |

<p class="after"><code>map_ldom</code> 要加 <code>--exclusive</code>。miniFE 對 rank 數的限制待確認，照樣提出。</p>

---
layout: textbook
chapter: Example · miniFE
class: adv
---

# 實例 miniFE - 驗證、確認與第三批

| 批次 | 候選 | 收益 | 95 % 區間 | 結果 |
| --- | --- | ---: | ---: | --- |
| 驗證 | `map_ldom` | +8.8 % | +8.1 到 +9.4 % | 通過 Holm |
| 驗證 | 每台 rank 減半 | −25.7 % | −27.6 到 −23.9 % | 有害 |
| 驗證 | 節點數減半 | −87.2 % | −90.2 到 −84.3 % | 有害 |
| 確認 | `map_ldom` | +9.3 % | +8.3 到 +10.2 % | 確認 |
| 第三批 | `map_ldom` | +9.6 % | +8.8 到 +10.5 % | 沒有害 |

::note::
每格 10 次，和基準交錯、隨機排序。

Holm：單側檢定收益 > 3 %，α ＝ 0.025。

---
layout: textbook
chapter: Example · miniFE
class: adv
---

# 實例 miniFE - 和正確答案比

| 項目 | 結果 |
| --- | --- |
| STREAM 敏感度 | +37.3 %，區間 +32.9 到 +41.9 % |
| 記憶體放到遠端 | 跨 CPU 慢 347.8 %，遠端頁約 18 %，暴露約 64 % |
| 正確答案 | 記憶體位置、記憶體頻寬 |
| 工具的第一類別 | 記憶體頻寬，分類對 |
| 建議 | 就是固定規則，收益 +8.9 %，打平 |

::note::
程式怕遠端記憶體，但綁在原地的探測量不到反應。

掃描裡最好的是綁在原地，+9.2 %。

---
layout: textbook
chapter: Evidence · 試點
class: adv
---

# 試點的逐程式證據 - 修正前的規則

<table class="dense">
  <thead><tr><th>程式</th><th>通訊</th><th>頻寬探測</th><th>工具</th><th>STREAM</th><th>網卡大訊息</th><th>正確答案</th></tr></thead>
  <tbody>
    <tr><td>EP</td><td class="num">0.2 %</td><td>0.6 到 8.7 %</td><td>無法判定</td><td class="num">−23.7 %</td><td class="num">−0.8 %</td><td>CPU</td></tr>
    <tr><td>CG</td><td class="num">22.6 %</td><td>8.0 到 13.1 %</td><td>頻寬</td><td class="num">+86.9 %</td><td class="num">+3.5 %</td><td>頻寬、網路</td></tr>
    <tr><td>FT</td><td class="num">12.6 %</td><td>15.3 到 19.9 %</td><td>頻寬</td><td class="num">+62.5 %</td><td class="num">+13.0 %</td><td>頻寬、網路</td></tr>
    <tr><td>IS</td><td class="num">27.0 %</td><td>12.5 到 23.1 %</td><td>頻寬</td><td class="num">+86.8 %</td><td class="num">+0.7 %</td><td>頻寬</td></tr>
    <tr><td>HPCG</td><td class="num">1.5 %</td><td>14.9 到 21.3 %</td><td>頻寬</td><td class="num">+135.8 %</td><td class="num">+28.2 %</td><td>頻寬、網路</td></tr>
    <tr><td>miniFE</td><td class="num">2.0 %</td><td>20.5 到 24.8 %</td><td>頻寬</td><td class="num">+192.9 %</td><td class="num">+27.5 %</td><td>頻寬、網路</td></tr>
    <tr><td>LAMMPS</td><td class="num">2.8 %</td><td>1.3 到 4.0 %</td><td>無法判定</td><td class="num">+18.6 %</td><td class="num">+1.3 %</td><td>頻寬</td></tr>
    <tr><td>GROMACS</td><td class="num">9.8 %</td><td>2.1 到 2.7 %</td><td>CPU</td><td class="num">−19.4 %</td><td class="num">+25.3 %</td><td>網路</td></tr>
  </tbody>
</table>

<p class="after">通訊：關鍵 rank 的通訊比例。頻寬探測：最不利的下界到上界。STREAM、網卡：扣掉對照後的敏感度。</p>

---
layout: textbook
chapter: Evidence · 雙 NUMA 節點
class: adv
---

# 雙 NUMA 節點的逐程式證據 - 修正前的規則

<table class="dense">
  <thead><tr><th>程式</th><th>通訊</th><th>位置探測</th><th>頻寬探測</th><th>工具</th><th>STREAM</th><th>正確答案</th></tr></thead>
  <tbody>
    <tr><td>EP</td><td class="num">0.1 %</td><td class="num">−0.2 %</td><td>2.7 到 3.7 %</td><td>無法判定</td><td class="num">−61.4 %</td><td>量不出來</td></tr>
    <tr><td>CG</td><td class="num">23.0 %</td><td class="num">−0.1 %</td><td>14.3 到 21.2 %</td><td>頻寬</td><td class="num">+8.1 %</td><td>頻寬</td></tr>
    <tr><td>FT</td><td class="num">9.3 %</td><td class="num">+6.4 %</td><td>11.0 到 18.6 %</td><td>位置</td><td class="num">−21.5 %</td><td>量不出來</td></tr>
    <tr><td>IS</td><td class="num">24.3 %</td><td class="num">+4.8 %</td><td>19.3 到 27.3 %</td><td>位置</td><td class="num">+0.8 %</td><td>量不出來</td></tr>
    <tr><td>miniFE</td><td class="num">2.9 %</td><td class="num">+6.7 %</td><td>12.7 到 17.6 %</td><td>位置</td><td class="num">+9.3 %</td><td>頻寬</td></tr>
    <tr><td>LAMMPS</td><td class="num">5.3 %</td><td class="num">+0.1 %</td><td>4.1 到 8.3 %</td><td>頻寬</td><td class="num">−35.1 %</td><td>CPU</td></tr>
    <tr><td>GROMACS</td><td class="num">8.9 %</td><td>沒有資料</td><td>−33.7 到 −1.7 %</td><td>CPU</td><td class="num">−49.6 %</td><td>網路</td></tr>
  </tbody>
</table>

<p class="after">位置探測：綁在原地的收益。修正前的規則沒有遠端頁條件，所以 FT、IS、miniFE 的位置類觸發並排第一。</p>

---
layout: textbook
chapter: Evidence · 塞滿節點
class: adv
---

# 塞滿節點的兩個程式 - 修正後的規則

<table class="dense">
  <thead><tr><th>程式</th><th>通訊</th><th>位置探測</th><th>遠端頁</th><th>頻寬探測</th><th>工具</th><th>正確答案</th></tr></thead>
  <tbody>
    <tr><td>miniFE</td><td class="num">0.7 %</td><td class="num">−2.8 %</td><td class="num">49.1 %</td><td>28.2 到 31.4 %</td><td>頻寬</td><td>位置、頻寬</td></tr>
    <tr><td>LAMMPS</td><td class="num">30.5 %</td><td>沒有資料</td><td class="num">56.3 %</td><td>−14.2 到 −9.8 %</td><td>無法判定</td><td>位置、頻寬</td></tr>
  </tbody>
</table>

<p class="after">LAMMPS：位置探測排不出來，位置類量不到，CPU 也量不到，所以無法判定。</p>

---
layout: textbook
chapter: Evaluation · 結果
class: adv
---

# 結果 - 三個情境都是分類差

<table class="tight">
  <thead><tr><th>程式</th><th>試點</th><th>雙 NUMA 節點</th><th>塞滿節點</th></tr></thead>
  <tbody>
    <tr><td>EP</td><td>放棄</td><td>量不出來</td><td>沒有送</td></tr>
    <tr><td>CG</td><td>對</td><td>對</td><td>不跑</td></tr>
    <tr><td>FT</td><td>對</td><td>量不出來</td><td>沒有送</td></tr>
    <tr><td>IS</td><td>對</td><td>量不出來</td><td>不跑</td></tr>
    <tr><td>HPCG</td><td>對</td><td>不跑</td><td>沒有送</td></tr>
    <tr><td>miniFE</td><td>對</td><td>錯</td><td>對</td></tr>
    <tr><td>LAMMPS</td><td>放棄</td><td>錯</td><td>放棄</td></tr>
    <tr><td>GROMACS</td><td>錯</td><td>錯</td><td>不跑</td></tr>
    <tr><td>答對數</td><td>5/8</td><td>1/4</td><td>1/2</td></tr>
  </tbody>
</table>

::note::
試點、雙 NUMA 節點用修正前的規則評估，塞滿節點用修正後的規則。

簡單基準：試點 6/8，雙 NUMA 節點 2/4。

好的門檻：≥ 80 % 而且高於基準。

---
layout: rows
chapter: Evaluation · 修正
class: adv
items:
  - label: 位置
    title: 探測量到綁核收益
    text: 雙 NUMA 節點上綁在原地快 4.8–6.7 %，遠端記憶體只占 0.7–1.4 %。修正：加上遠端頁 ≥ 7.5 %。
  - label: 排序
    title: 位置固定排第一
    text: 修正：兩個記憶體類別中，探測收益大的排第一。
  - label: 網路
    title: 50 % 從未觸發
    text: 15 個程式最高 27 %，試點的 GROMACS 網卡加壓卻慢 25.3 %。沒有修改。
  - label: 評估
    title: cache 對照被拖慢
    text: 雙 NUMA 節點上 cache 對照在 STREAM 下慢 166–171 %。修正：工作集縮到 L2 以內。
---

# 錯在哪裡與修正

::note::
試點、雙 NUMA 節點用修正後的規則離線重算，仍是分類差。

塞滿節點重評：LAMMPS 的位置探測沒有資料而放棄，照規則停下。

---
layout: rows
chapter: Next
class: adv
items:
  - label: 線索 1
    title: 正確答案常是集合
    text: 試點的 CG、FT、HPCG、miniFE 是頻寬加網路，塞滿節點的 miniFE 是位置加頻寬。
  - label: 線索 2
    title: 打平可能是轉移
    text: 試點已套固定規則，剩下多卡在頻寬，每台 rank 減半在 15 個程式都有害。
  - label: 線索 3
    title: 降頻耦合
    text: 節點塞滿時核心頻率從 2.98 降到 2.79 GHz，每個時脈的工作量不變。
  - label: 先備
    title: 修前修後各量一次
    text: 定義敏感度向量，先修好加壓與對照，用已知有效的修法先試。
---

# 下一步 - 修掉一個瓶頸之後，下一個是誰

::note::
研究問題：同一個程式修掉一個瓶頸後，敏感度向量怎麼變。

線索 2 是推論。

先試的程式：塞滿節點的 miniFE、前一個實驗的 MG、雙 NUMA 節點的 FT 與 miniFE。
