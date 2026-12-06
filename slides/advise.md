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

1. 動機：E1 的兩個發現
2. 分類：共同的量與四個類別
3. 建議：候選、警告、驗證與確認
4. 評估方法與結果
5. 下一步

---
layout: rows
chapter: Motivation · E1
class: adv
items:
  - label: 發現 1
    title: 固定規則很接近最好
    text: 分散到 8 個 node 比預設快 3.4–60.0 %，比綁在原地好或打平。
  - label: 發現 2
    title: 沒驗證的建議有害
    text: 擠到網卡旁慢 5.0–65.4 %，<code>--cpu-bind=cores</code> 比綁在原地差 1.5–64.9 %。
---

# E1 的兩個發現

::note::
E1：4 台、每台 16 rank，預設不綁核。

分散到 8 個 node：`map_ldom` 平均分配，稱為 R1。

所以要先判斷類別，而且驗證後才建議。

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

通訊比例是下界，含同機共享記憶體的複製與等其他 rank 的時間。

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
目前版本：advise-thresholds/5。

/5 是看過 P、S2 的結果後改的，改了規則，沒有改任何既有的值。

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

E1 的收益估計只有實測的 0.001–0.0024 倍。

---
layout: textbook
chapter: Suggest · 警告
class: adv
---

# 警告清單 - 只提醒，不主動建議

| 設定 | E1 的結果 |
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
chapter: Evaluation · 結果
class: adv
---

# 結果 - 三個 scenario 都是分類差

<table class="tight">
  <thead><tr><th>程式</th><th>P</th><th>S2</th><th>S1</th></tr></thead>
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
P、S2 用 /4 評估，S1 用 /5。

簡單基準：P 6/8，S2 2/4。

好的門檻：≥ 80 % 而且高於基準。

---
layout: rows
chapter: Evaluation · 修正
class: adv
items:
  - label: 位置
    title: 探測量到綁核收益
    text: S2 綁在原地快 4.8–6.7 %，遠端記憶體只占 0.7–1.4 %。修正：加上遠端頁 ≥ 7.5 %。
  - label: 排序
    title: 位置固定排第一
    text: 修正：兩個記憶體類別中，探測收益大的排第一。
  - label: 網路
    title: 50 % 從未觸發
    text: 15 個程式最高 27 %，P 的 GROMACS 網卡加壓卻慢 25.3 %。沒有修改。
  - label: 評估
    title: cache 對照被拖慢
    text: S2 在 STREAM 下慢 166–171 %。修正：工作集縮到 L2 以內。
---

# 錯在哪裡與修正

::note::
P、S2 用修正後的規則離線重算，仍是分類差。

S1 重評：LAMMPS 的位置探測沒有資料而放棄，照規則停下。

---
layout: textbook
chapter: Next
class: adv
---

# 下一步
