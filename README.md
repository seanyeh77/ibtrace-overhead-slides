# ibtrace 報告簡報

ibtrace 的報告簡報，都採 Textbook 版型，放在同一個 Slidev 專案 [slides/](slides/) 裡，共用版型與元件。

| 簡報 | 入口檔 | 內容 | 線上版 |
| --- | --- | --- | --- |
| Tracer Overhead | `slides.md` | tracer 對量測的擾動、三項優化、量測方法與正確性檢查，共 26 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/ |
| Counterfactual Attribution | `attribution.md` | 零基礎版：用重新登記記憶體的案例串起全場，依序是反直覺的現象、用 trace 找原因、研究問題、預測模型、驗證與使用方式；每一部分的開頭寫出它要回答的問題，最後停在收益大小的兩個誤差來源；以實際的 bash 指令與 ibtrace 輸出舉例，共 65 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/attribution/ |
| 擴充與後續版本 | `extension.md` | 接續上一份：回顧第二版的結果與兩個誤差來源、還沒涵蓋的優化與在途數的新動作、第三版的三個改動與開發資料上的結果、定版與已知限制、評估協定與節點健康檢查、新程式上的評估結果與事後分析、第四版的改動與評估結果、跨 NUMA 的發現、第五版的改動與評估結果，共 62 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/extension/ |
| 成果總整 | `final.md` | 只講最後的方法與成果，不提版本演進：問題與案例、方法（量測、模型、校準）、五類優化動作、評估方法、與傳統做法的比較、網卡設定的新動作、跨 NUMA 等發現、限制與未來工作，共 31 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/final/ |
| 驗證細節 | `validation.md` | 最終評估怎麼做：一組的組成、三個 NPB 程式與五種情境、時間 T 的定義、實測 ΔT 與對照組、本研究與 counter、profiler 做法各自怎麼預測、四個指標的算法、18 組的完整結果，另含網格與 NPB 三個程式的概念及 class 的選擇理由，共 42 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/validation/ |
| 事後分析 | `posthoc.md` | 第 9 階段在九個階段中的位置，以及 v6 的 LU 網卡組為什麼沒有預測（模型的 IndexError、重播校準的截斷、修法），用逐步動畫解釋為什麼切單位、模型怎麼找單位、兩個錯誤，以及為什麼要演練通訊來量網卡、演練實際怎麼做、錨點怎麼設定、第 95 圈怎麼選、順序差一格與四種修法（同一頁 24 步連續動畫），共 15 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/posthoc/ |
| E1 實驗 | `e1.md` | 真實預設下的瓶頸：實驗設計、NUMA 與比較的綁法、兩段的結果（綁核、固定規則、網卡與擠、長時間執行、偵測器與估計）、初步判讀與待討論的問題；講稿在 `SCRIPT-e1.md`，共 15 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/e1/ |
| advise | `advise.md` | 依瓶頸分類的參數建議（分類規則 /5）：E1 的兩個發現、advise 的流程、關鍵 rank 與通訊時間比例的算法、閒置 progress 為什麼讓通訊比例成為下界、四個類別的觸發條件與頻寬探測的算式、頻寬探測區間的逐步動畫（點滑到平均、區間展開）、三種結果、CPU 與無法判定、分類的完整流程（決策樹，鏡頭放大與平移的動畫）、門檻的定法、候選、驗證與確認、以 S1 miniFE 為例走完整個流程、P／S2／S1 逐程式的證據、結果與修正；頁與頁之間用 View Transitions 轉場（標題與內容在原位置變換，內容依前進或後退方向滑入）；講稿在 `SCRIPT-advise.md`，共 33 張；不用代號，情境寫成試點、塞滿節點、雙 NUMA 節點、已綁錯核 | https://seanyeh77.github.io/ibtrace-overhead-slides/advise/ |
| MPI 層與逐段計數器 | `mpi.md` | ibtrace 新加的 MPI 層與逐段計數器：MPI 呼叫的邊界原本看不到、C 與 Fortran 兩條攔截路徑（逐步動畫）、每筆記錄的六個值、在進出 MPI 的地方讀計數器（兩個 rank 的時間軸，逐步動畫，數字是 job 2128153 的量測值）、六個事件與三種狀態、計算與在 MPI 裡等計數器分不開的實例、已知答案的驗證、成本與單一窗口的偏差、下一步；講稿在 `SCRIPT-mpi.md`，共 10 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/mpi/ |
| 總整報告 | `overview.md` | 給沒看過這個專題的資工系聽眾，約 30–40 分鐘：問題與動機、五個測試程式的動畫（MG、LU、BT 各有計算與通訊兩張，MG 另有一張講為什麼用粗網格，allreduce、alltoall 各一張）、量測工具（架構、代價、正確性、評估方法）、預測收益的嘗試與教訓（關鍵路徑與預測結果的逐步動畫）、從真實預設出發的診斷（advise 與分類的結果）、回頭把量測做準（計數器、已知答案驗證、MPI 層、時鐘與計數器同一刻讀的逐步動畫）、還沒解決的問題與下一步；詳細的報告筆記在 `NOTES-overview.md`，共 43 張 | https://seanyeh77.github.io/ibtrace-overhead-slides/overview/ |

Tracer Overhead 簡報中的 overhead 數字（0.7–4.5 µs、降至 18–43 %）含有 ring 的 page fault；預先配置 ring 之後的數字見 Counterfactual Attribution 第 36 張。

## 簡報

```bash
cd slides
npm install
npm run dev                      # 本機預覽 Tracer Overhead，按 p 開講者模式
npx slidev attribution.md        # 本機預覽 Counterfactual Attribution
npx slidev extension.md          # 本機預覽 擴充與後續版本
npx slidev final.md              # 本機預覽 成果總整
npx slidev validation.md         # 本機預覽 驗證細節
npx slidev posthoc.md            # 本機預覽 事後分析
npx slidev e1.md                 # 本機預覽 E1 實驗
npx slidev advise.md             # 本機預覽 advise
npx slidev mpi.md                # 本機預覽 MPI 層與逐段計數器
npx slidev overview.md           # 本機預覽 總整報告
npm run build                    # 輸出靜態網頁到 slides/dist
```

| 檔案 | 內容 |
| --- | --- |
| `slides.md` | 設定、封面與報告重點，依序引入 `pages/` |
| `pages/00-setup.md` | 背景名詞、ibtrace 架構圖、量測設計（C0 到 C3 四種條件） |
| `pages/01-findings.md` | 主要發現：transport 比較被放大、snprintf 與 CLOCK_MONOTONIC 定義、span 與三項優化的程式碼、成本來源、優化結果、關鍵路徑 |
| `pages/02-method.md` | 量測方法：四條原則、量測解析度 |
| `pages/03-correctness.md` | 正確性：MADV_WIPEONFORK、golden、manifest 定義，優化不改輸出 |
| `pages/04-summary.md` | 重點整理與下一步 |
| `attribution.md`、`attr/` | Counterfactual Attribution 的入口與各部分：反直覺的現象、用 trace 找原因、研究問題、預測模型、可信的資料、評估結果、使用方式、還沒涵蓋的優化、重點整理 |
| `components/` | 圖表元件 `GroupedBars`、`HBars`、`DotCI`、架構圖 `ArchDiagram`、定義頁圖 `Dg*`、程式碼對照 `ConfigDiff`，以及 `Note`、`Tile`；`At*` 是 Counterfactual Attribution 的圖 |
| `layouts/`、`styles/` | Textbook 版型與樣式 |

push 到 main 且 `slides/` 有變動時，GitHub Actions 會自動建置兩份簡報並部署到 GitHub Pages，第二份放在 `/attribution/`。

## 匯出

用 slidev-decks skill（teaching-materials-style 1.39.0 以上）的 `finish_deck.py`，在 `slides/` 執行。`--export` 選格式，用逗號分隔：`pdf`、`pdf-clicks`（每按一下一頁）、`pdf-pictures`、`png`、`pptx`、`pptx-editable`、`pptx-editable-clicks`、`md`。`--export-only` 只匯出，不檢查。匯出的檔案不進 git。

```bash
PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 npm ci
uv run --no-project --with playwright python <skill>/scripts/finish_deck.py overview.md --export pdf,pptx --export-only
```
