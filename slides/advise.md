---
theme: none
title: ibtrace · advise
titleTemplate: '%s'
colorSchema: light
canvasWidth: 1920
aspectRatio: 16/9
lineNumbers: false
transition: none
routerMode: hash
drawings:
  enabled: false
layout: cover
class: adv
subtitle: 依瓶頸分類提出參數，驗證後才建議：設計、評估方法與結果
---

# ibtrace advise

---
layout: objectives
chapter: Overview
class: adv
---

# 報告內容

1. 背景：ibtrace 記錄的資料與 E1 的發現
2. 設計：先分類，再驗證後才建議
3. 評估方法：加壓實驗與四個 scenario
4. 結果：P、S2 與修正後的 S1
5. 結論與下一步

---
layout: textbook
chapter: Background · ibtrace
class: adv
---

# ibtrace 記錄的資料

| 資料 | 取得方式 | advise 的用途 |
| --- | --- | --- |
| UCX 與 verbs 呼叫的時間軸 | `libibtrace.so` | 通訊時間的比例 |
| 網卡計數器 | `ibmon` 取樣 | 網卡的流量 |
| 每個 rank 在哪顆 CPU 執行 | schedstat 取樣 | rank 有沒有換過 NUMA node |
| 記憶體頁在哪個 node | `numa_maps` | 遠端頁的比例 |

::note::
不需要特權，不改程式，也不重新編譯。

`libibtrace.so` 用 LD_PRELOAD 載入被測程式，攔截呼叫。

---
layout: textbook
chapter: Background · E1
class: adv
---

# E1 - 一條固定規則就很接近最好

| 程式 | 綁在原地 | 依序綁核 | 分散到 8 個 node |
| --- | ---: | ---: | ---: |
| LU | +1.3 % | −0.2 % | +3.4 % |
| BT | +12.5 % | −0.6 % | +18.6 % |
| MG | +37.7 % | +13.8 % | +60.0 % |
| allreduce | +46.5 % | +11.8 % | +50.2 % |
| alltoall | +10.2 % | +1.3 % | +12.1 % |

::note::
E1：4 台、每台 16 rank，srun 預設不綁核。

三欄都和預設不綁比較，正值代表變快。

分散到 8 個 node：`map_ldom` 平均分配，之後稱為 R1。

---
layout: textbook
chapter: Background · E1
class: adv
---

# E1 - 沒驗證的建議會有害

| 偵測器的建議 | 結果 | 比較基準 |
| --- | --- | --- |
| 擠到網卡旁 | 5 個程式都有害，−5.0 % 到 −65.4 % | 預設不綁 |
| `--cpu-bind=cores` | 5 個程式都較差，−1.5 % 到 −64.9 % | 綁在原地 |
| 關閉同機共享記憶體 | allreduce −166 % | 綁好的預設 |
| rendezvous 門檻 2 MB | allreduce −57.7 % | 綁好的預設 |

::note::
「沒綁核」在 5 個程式都觸發，包括沒有收益的 LU。

偵測器分不出哪個程式有收益。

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
layout: rows
chapter: Design · 假說
class: adv
items:
  - label: H1
    title: 固定規則會失效
    text: R1、R2 沒有收益或有害時，工具的候選仍有空間。
  - label: H2
    title: 分類正確
    text: 工具判斷的類別和加壓實驗量到的一致。
  - label: H3
    title: 建議不會有害
    text: 回報為建議的參數，在獨立重跑上不會變慢。
---

# 要驗證的三個假說

::note::
分類好：正確率 ≥ 80 %，而且高於簡單基準。

簡單基準：一律猜該 scenario 最常見的類別。

無法判定算錯。

---
layout: figure
chapter: Method · 正確答案
class: adv
clicks: 3
takeaway: Stressor 加壓程式、Control programs 對照程式、sensitivity 敏感度、CI 信賴區間
---

# 正確答案 - 用加壓實驗量，不靠工具

<AdvStress />

---
layout: textbook
chapter: Method · scenario
class: adv
---

# 四個 scenario

| 代號 | 條件 | 基準設定 | 程式 |
| --- | --- | --- | ---: |
| P | 8 個 NUMA node，每台 16 rank | R1 | 8 個 |
| S1 | 8 個 NUMA node，每台 96 rank | 預設不綁 | 5 個 |
| S2 | 2 個 NUMA node，每台 16 rank | 預設不綁 | 7 個 |
| S3 | 8 個 NUMA node，每台 16 rank | `--cpu-bind=cores` | 8 個 |

::note::
每個 scenario 用 4 台。

程式：NPB 的 EP、CG、FT、IS，HPCG、miniFE、LAMMPS、GROMACS。

S1 的 CG、IS、GROMACS 的 trace 寫不下，不跑。

S2 不跑 HPCG。

---
layout: textbook
chapter: Method · 決策樹
class: adv
---

# 決策樹 - 事先寫定看到結果怎麼做

<table>
  <thead>
    <tr><th>分類</th><th>建議勝過</th><th>建議打平</th><th>建議較差</th></tr>
  </thead>
  <tbody>
    <tr><td>分類好</td><td>主要主張，繼續</td><td>主張診斷正確，繼續</td><td>修候選規則，重評一次</td></tr>
    <tr><td>分類差</td><td colspan="2">停下來問，同意才修分類、重評一次</td><td>停止工具開發</td></tr>
  </tbody>
</table>

::note::
勝過：工具收益減 R1、R2 中較好者，95 % 區間下界 > +3 %。

較差：同一個差值的上界 < −3 %。

每種修正只能重評一次，而且要用新的 scenario。

---
layout: textbook
chapter: Results · P
class: adv
---

# P - 分類 5/8，低於基準 6/8

<table class="tight">
  <thead><tr><th>程式</th><th>工具判斷</th><th>正確答案</th><th>分類</th></tr></thead>
  <tbody>
    <tr><td>EP</td><td>無法判定</td><td>CPU</td><td>放棄</td></tr>
    <tr><td>CG</td><td>頻寬</td><td>頻寬、網路</td><td>對</td></tr>
    <tr><td>FT</td><td>頻寬</td><td>頻寬、網路</td><td>對</td></tr>
    <tr><td>IS</td><td>頻寬</td><td>頻寬</td><td>對</td></tr>
    <tr><td>HPCG</td><td>頻寬</td><td>頻寬、網路</td><td>對</td></tr>
    <tr><td>miniFE</td><td>頻寬</td><td>頻寬、網路</td><td>對</td></tr>
    <tr><td>LAMMPS</td><td>無法判定</td><td>頻寬</td><td>放棄</td></tr>
    <tr><td>GROMACS</td><td>CPU</td><td>網路</td><td>錯</td></tr>
  </tbody>
</table>

::note::
頻寬：記憶體頻寬。

基準：全部猜頻寬，對 6 個。

8 個程式的建議都和 R1 打平。

---
layout: textbook
chapter: Results · S2
class: adv
---

# S2 - 分類 1/4，建議較差

<table class="tight">
  <thead><tr><th>程式</th><th>工具判斷</th><th>正確答案</th><th>分類</th></tr></thead>
  <tbody>
    <tr><td>EP</td><td>無法判定</td><td>量不出來</td><td>不計分</td></tr>
    <tr><td>CG</td><td>頻寬</td><td>頻寬</td><td>對</td></tr>
    <tr><td>FT</td><td>位置</td><td>量不出來</td><td>不計分</td></tr>
    <tr><td>IS</td><td>位置</td><td>量不出來</td><td>不計分</td></tr>
    <tr><td>miniFE</td><td>位置</td><td>頻寬</td><td>錯</td></tr>
    <tr><td>LAMMPS</td><td>頻寬</td><td>CPU</td><td>錯</td></tr>
    <tr><td>GROMACS</td><td>CPU</td><td>網路</td><td>錯</td></tr>
  </tbody>
</table>

::note::
位置：記憶體位置。

基準：全部猜頻寬，對 2 個。

IS 的建議沒通過確認，R1 快 5.1 %，所以較差。

---
layout: rows
chapter: Diagnosis · 分類錯的原因
class: adv
items:
  - label: 網路
    title: 門檻太高
    text: 門檻 50 %，15 個程式最高 27 %。GROMACS 只有 9.8 %，網卡加壓卻慢 25.3 %。
  - label: 位置
    title: 探測量錯對象
    text: 量到的是綁核的收益，快 4.8–6.7 %，遠端記憶體只占 0.7–1.4 %。
  - label: 評估
    title: cache 對照被拖慢
    text: S2 的 cache 對照在 STREAM 下慢 166–171 %，扣掉後頻寬效應被減掉。
---

# 分類錯的原因

::note::
門檻：關鍵 rank 的通訊時間比例。

15 個程式：P 的 8 個加 S2 的 7 個。

位置的數字來自 S2 的 IS、FT、miniFE。

---
layout: textbook
chapter: Diagnosis · 修正
class: adv
---

# 修正與重評

| 修正 | 內容 |
| --- | --- |
| 類別排序 | 兩個記憶體類別都觸發時，探測收益大的排第一 |
| 位置類 | 另外要求遠端頁 ≥ 7.5 % |
| cache 對照 | 工作集縮到 L2 以內，1 MiB |
| traced run | 只記事先寫定的一段，計時的 run 不變 |

<p class="after">離線重算 P、S2：P 對 5 個、基準 6 個，S2 對 2 個、基準 2 個。</p>

::note::
照決策樹應該停止開發，這次改成修正後重評一次。

重評：S1 一次送一個程式，第一個分類錯或放棄就全部停。

---
layout: textbook
chapter: Results · S1 重評
class: adv
---

# S1 重評 - miniFE 對，LAMMPS 放棄

<table>
  <thead><tr><th>項目</th><th>miniFE</th><th>LAMMPS</th></tr></thead>
  <tbody>
    <tr><td>工具判斷</td><td>記憶體頻寬</td><td>無法判定</td></tr>
    <tr><td>正確答案</td><td colspan="2">記憶體位置、記憶體頻寬</td></tr>
    <tr><td>工具的建議</td><td>R1，確認時快 9.3 %</td><td>沒有</td></tr>
    <tr><td>R1 的收益</td><td>+8.9 %</td><td>+6.1 %</td></tr>
    <tr><td>建議</td><td>打平</td><td>較差</td></tr>
  </tbody>
</table>

::note::
LAMMPS：位置類的探測沒有資料。

每台 96 rank 時，有 NUMA node 沒有空的 CPU。

照規則全部停，其他程式不送。

---
layout: textbook
chapter: Lessons · 工程
class: adv
---

# 工程上的限制與處理

| 問題 | 處理 |
| --- | --- |
| P 的 CG 一次 traced run 寫 61 GB | 壓縮、轉精簡格式，驗證後才刪 |
| S1 的 CG 每台要寫 4.73 GB/s，磁碟 1.90 GB/s | S1 的 CG、IS、GROMACS 不跑 |
| S1 的 HPCG 分析一次 3,911 s | 排程紀錄只讀一次，降到 211 s |
| 每台 96 rank 時位置探測沒有資料 | 當作沒有資料，報告寫原因 |

::note::
211 s 的輸出和原本逐欄相同。

S1 的 GROMACS 一次約 4.3 TB，是推論。

---
layout: textbook
chapter: Summary · 結論
class: adv
---

# 結論 - 三個 scenario 都是分類差

<table class="tight">
  <thead><tr><th>程式</th><th>P</th><th>S2</th><th>S1 重評</th></tr></thead>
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
工具的主張不成立。

E1 的發現與加壓的評估方法仍可報告。

基準：P 6/8，S2 2/4。

---
layout: textbook
chapter: Next
class: adv
---

# 下一步
