# Glue Coding Skill 評估與演化方法研究

## Executive Summary

### 結論

目前的 `glue-coding` skill 與 `evolve.py` 尚不能產生可信、可重現、可用於 promotion 的技能改善證據。問題不在於缺少更多規則，而在於評估對象、執行環境、grader 與資料切分沒有隔離。

最優先的修正有五項：

1. **先建立符合 Agent Skills 規範的 canonical skill package。** repo 目前的 `skill.md` 缺少起始 YAML delimiter 與必要的 `name`；已安裝的 `C:\Users\user\.skills-manager\skills\glue-coding\SKILL.md` 雖有 delimiter，仍缺 `name`，而且內容落後於 repo。官方規範要求 skill 以目錄封裝、包含 `SKILL.md`，frontmatter 必須有符合目錄名稱的 `name` 與 `description`；詳細內容應按需放入 `references/`，而非每次全量注入。[Agent Skills specification](https://agentskills.io/specification)
2. **把 discovery 與 behavior 分開評估。** 現有三個 eval 都直接把 skill 全文與全部 references 當 system instruction 注入，因此完全沒有測到 runtime 是否發現、載入或誤觸發 skill。需要另建正例、近似負例與不應觸發案例，量測 precision、recall、false-positive rate，並保存實際 skill-load trace。官方 description 評估指南也要求 should-trigger 與 should-not-trigger、重複執行及固定 train/validation split。[Optimizing skill descriptions](https://agentskills.io/skill-creation/optimizing-descriptions)
3. **恢復真正的 paired baseline。** Iteration 1 保存了 `with_skill` 與 `without_skill`，但目前 `evolve.py` 只執行 `with_skill`。後續每個 task/trial 應在相同 prompt、模型、harness、乾淨環境下比較 `no_skill`、`current_release` 與 `candidate`，並報告 paired delta、變異與區間，而非單一 pass rate。Agent Skills 官方評估指南明確建議每個案例都執行有技能與無技能／舊版本兩組。[Evaluating skill output quality](https://agentskills.io/skill-creation/evaluating-skills)
4. **禁止 infrastructure failure 驅動 prompt refinement。** HTTP 403/500、API timeout、JSON transport failure、`npm install`、test collection、lockfile/node_modules 不一致應標成 infrastructure 或 harness failure，隔離重跑，不得送入 refiner。Iteration 6 的 HTTP 500 與 test collection failure 都被當成技能失敗，現有程式隨後直接覆寫 `skill.md`，會讓技能學習與任務能力無關的噪音。
5. **拆開 runner、grader、refiner 與 promotion authority。** 目前三者使用同一個 `model`；critic 又把 skill 規則重寫成答案，因此容易出現 correlated bias 與 circular evaluation。機械條件優先由 deterministic grader 驗證；主觀品質才交給與 runner 不同的 judge，採 blind、order swap、重複判斷並以人工樣本校準。LLM judge 研究已記錄 position、verbosity、self-enhancement 等偏差，且更大規模研究顯示 position bias 會因 judge 與 task 而異。[MT-Bench / Chatbot Arena judge study](https://arxiv.org/abs/2306.05685)；[systematic position-bias study](https://arxiv.org/html/2406.07791)

### 對既有證據的判定

- **可確認的 repo 靜態事實：** frontmatter／安裝結構不符合 canonical Agent Skills package；references 有大量無條件 `MUST`；repo 與已安裝版本漂移；安裝器產生多種 runtime-specific legacy 檔案，但沒有一個共同的標準來源目錄。
- **可確認的 workspace 實測紀錄：** Iteration 1 報告聲稱 9/9 對 4/9，但缺模型、provider、採樣參數、runner trace 與 grader provenance；Iteration 2–3 缺 benchmark JSON；Iteration 4 是三個 HTTP 403；Iteration 5 沒有完整 benchmark；Iteration 6 是 1/3，包含 HTTP 500 與 test collection failure。
- **不能由現有資料證明的事項：** skill 對未見提示是否泛化、跨模型是否穩定、跨 runtime 是否能被正確發現、100% 與 33% 的差異是否超過隨機變異、Iteration 2–3 的 token／時間改善是否可重現、refinement 是否真的改善 held-out 行為。

本輪只做靜態閱讀與網路研究，**沒有執行 `evolve.py`、任何測試、專案程式、安裝器或依賴安裝**。因此，所有涉及 runtime 行為、測試失敗根因及未來改善幅度的判斷均屬設計分析或待驗證假說，不是本輪實測結果。

## 研究範圍與方法

### 本機資料

本輪閱讀：

- repo：`skill.md`、`references/*.md`、`handoverbook.md`、`README.md`、`install.ps1`、`install.sh`
- workspace：`scripts/evolve.py`、`evals/evals.json`、Iteration 1–6 可見的 benchmark／grading／timing／candidate 與 sandbox/template 狀態
- 已安裝 skills：`glue-coding/SKILL.md`、`writing-skills/SKILL.md`、`research/SKILL.md`

### 外部資料

外部研究優先使用 Agent Skills 與 Anthropic 官方資料、原始論文及官方專案。每項外部結論以 inline citation 標示；報告不把外部方法直接當成本 workspace 已具備的功能。

### 證據標籤

| 標籤 | 意義 |
|---|---|
| **[Repo 靜態發現]** | 由 `glue-coding-skill` repo 內容直接觀察，不代表 runtime 已執行 |
| **[Workspace 實測證據]** | workspace 已保存的輸出、grading、benchmark 或 sandbox 狀態；可信度受 provenance 完整度限制 |
| **[外部來源結論]** | 官方規範、官方工程文章或原始研究的結論 |
| **[建議]** | 本報告提出、尚未在本 workspace 驗證的改造方案 |

## 現況證據

### 1. SKILL.md、frontmatter 與 package 結構

**[Repo 靜態發現]** repo 根目錄使用小寫 `skill.md`，內容第一行直接是 `description:`，後面才出現 `---`。因此它不是「以 YAML frontmatter 開始」的有效 `SKILL.md`。它也沒有必要的 `name`。目前 rubric 與 handoverbook 卻將 A1 Frontmatter & SDO 評為 5/5，顯示自評 gate 沒有對實際檔案做可靠驗證。

**[Repo 靜態發現]** 已安裝的 `C:\Users\user\.skills-manager\skills\glue-coding\SKILL.md` 有起始 `---`，但仍缺 `name`，且內容是舊版：沒有 repo v2.4 的 dependency scorecard、async lifecycle、unique exports 等完整規則。這造成「repo 評估的是一份內容，runtime 實際載入另一份內容」的 treatment mismatch。

**[外部來源結論]** Agent Skills 規範要求：

- skill 是一個目錄，至少包含 `SKILL.md`；
- `SKILL.md` 必須以 YAML frontmatter 開始；
- `name` 與 `description` 都是必要欄位；
- `name` 必須符合小寫英數與 hyphen 規則，並與父目錄同名；
- `references/`、`scripts/`、`assets/` 應留在 skill root 下，以相對路徑按需載入；
- 建議主檔小於 500 行，較長資料移至 references。[Agent Skills specification](https://agentskills.io/specification)

**判定：** repo 應先建立唯一 canonical package，例如：

```text
glue-coding/
├── SKILL.md
├── references/
│   ├── dependency-evaluation.md
│   ├── integration-patterns.md
│   └── security-patterns.md
└── evals/
```

`version`、`globs`、`alwaysApply` 若仍要供特定 runtime 使用，不應冒充跨 runtime 標準欄位。可放入規範允許的 `metadata`，或由 adapter 在發佈階段產生 runtime-specific manifest。

### 2. Description 與 discovery

**[Repo 靜態發現]** description 目前以產品名稱與版本開頭，包含 `FORCE TRIGGER`、工作流摘要、依賴決策規則及大量例子。它沒有採用「Use this skill when...」的意圖式描述，且 scope 幾乎覆蓋所有 integration、API、package manifest 與成熟套件使用場景。這會提高 recall，但也可能對單純 API 說明、既有程式閱讀、純 business logic 或只需 stdlib 的任務過度觸發。

**[外部來源結論]** Agent Skills 的 description 是 startup 時所有 skills 都會載入的 discovery metadata；官方指南建議以使用者意圖描述何時使用，保持精簡，並同時測試 should-trigger 與共享關鍵字的 near-miss should-not-trigger。相同 query 應重複執行，因為模型觸發具有非決定性。[Optimizing skill descriptions](https://agentskills.io/skill-creation/optimizing-descriptions)

**判定：** 現有三個 eval 都沒有經過 runtime discovery。`evolve.py` 的 `load_skill_context()` 直接把 skill 當 system instruction，因此無法計算：

- discovery recall：該觸發時是否載入；
- discovery precision：載入時是否真的相關；
- false-positive rate：近似負例是否誤載入；
- false-negative pattern：不明說「integration」時是否仍能發現。

### 3. 漸進式揭露被評估器繞過

**[Repo 靜態發現]** skill body 只在少數位置泛稱「See `references/...`」，沒有以可觀察條件告訴 agent 何時讀哪一份 reference。例如，dependency recommendation、event bridge、license review 應各自載入不同 reference。

**[Workspace 實測證據]** `load_skill_context()` 會遍歷 `references` 下所有 `.md` 並全部加入 system prompt。這不只載入 integration/security/dependency 文件，也會載入 `skill-iteration-rubric.md`。因此 workspace 測到的是「skill + 全部參考資料 + repo 自評規則」的 treatment，不是實際 Agent Skills 的 progressive disclosure。

**[外部來源結論]** 官方工程文章把 progressive disclosure 定義為三層：startup 僅載入 name/description、觸發後載入 `SKILL.md`、需要時才讀額外檔案；可執行 scripts 還能在不把內容塞進 context 的情況下提供決定性能力。[Anthropic Agent Skills engineering article](https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills) 官方 best practices 也建議用明確條件指示何時讀特定 reference，而非籠統要求讀整個目錄。[Best practices for skill creators](https://agentskills.io/skill-creation/best-practices)

### 4. 跨 runtime 安裝結構

**[Repo 靜態發現]** `install.ps1` 與 `install.sh` 將同一份 `skill.md` 轉成：

- `.cursor/rules/glue-coding.mdc`
- `.clinerules`
- `.windsurfrules`
- 多個全域 `skills/glue-coding.md`

對部分 runtime 還會剝除 frontmatter。references 則可能複製到 project root 的 `references/`，或直接放在某個 skills 目錄下，而不是 `glue-coding/references/`。這些輸出可作為 legacy runtime adapters，但不構成 Agent Skills 標準 package，也難以確保相對路徑與版本一致。

**[建議]** 發佈流程應採「canonical package + generated adapters」：

1. 只人工維護 `glue-coding/SKILL.md` 與其 resources。
2. 先以標準 validator 驗證 canonical package。
3. adapter 根據 runtime 生成 `.mdc`、`.clinerules` 等衍生檔。
4. 每個衍生檔寫入 canonical content hash 與版本 manifest。
5. 安裝後執行只讀 conformance check，確認 runtime 實際安裝內容的 hash 與 reference 路徑。

## 三個現有 eval 能測到什麼

| 問題 | 現況 | 判定 |
|---|---|---|
| Discovery precision | 三案都直接注入 skill；沒有負例 | **不能測** |
| Discovery recall | 沒有 runtime skill-load trace | **不能測** |
| 行為增益 | Iteration 1 有 with/without 摘要；目前 script 沒有 baseline | **只有低可信的早期跡象** |
| 負觸發 | 三案全是正例 | **不能測** |
| 條件治理 | critic 把 resilience、validation、idempotency 等寫成固定答案 | **不能可靠測** |
| 跨 task 泛化 | 六輪重複相同三個 prompt | **不能測** |
| 跨模型泛化 | 可見自動輪次只記錄單一 runner model | **不能測** |
| 穩定性 | 每 task 只有一個 trial，無變異 | **不能測** |
| 成本效益 | 有部分 timing/token 數字，但 provenance 與計時範圍不完整 | **不能做可靠比較** |

### Circular evaluation 的具體來源

**[Workspace 實測證據]** `dependency-decision` 的 assertion 包含「解釋膠水編程原則」。這會獎勵覆誦 skill 品牌語言，而不是改善使用者決策。真正可觀察的 outcome 應是：是否拒絕從零實作 PDF parser、是否根據需求比較候選、是否查證 license／maintenance／security、是否避免捏造即時數據。

**[Workspace 實測證據]** `audit_compliance()` 把六條 skill 規則直接寫進 critic system prompt。critic 的成功條件因此源自被評估 prompt 本身，而非獨立產品需求或 gold rubric。refiner 再依這個 critic 修 skill，形成「skill 規則 → critic 答案 → skill 新規則」的閉環。

**[Workspace 實測證據]** 同一 `model` 參數同時傳給 runner、critic 與 refiner。同模型家族可能共享偏好、盲點與格式傾向；critic 也可能偏好與自己生成風格相近的輸出。LLM-as-a-judge 原始研究明確討論 self-enhancement、position 與 verbosity bias，因此單一同模型 judge 不應成為 promotion 的唯一依據。[Judging LLM-as-a-Judge](https://arxiv.org/abs/2306.05685)

## Workspace 實測證據的可信度

### Iteration 1

**可見證據：** 三個 eval 各有 `with_skill`、`without_skill`、`grading.json` 與 `timing.json`；benchmark 報告為 9/9 對 4/9。

**限制：**

- 沒有記錄 provider、完整 model ID、temperature、seed、runtime、runner prompt hash、skill hash、grader model／版本或人工 reviewer。
- 每組似乎只有一個 output，`3/3` 代表三條 assertions，不是三次獨立 trials。
- `grading.json` 只有 pass 與自然語言 evidence，沒有 grader provenance 或 deterministic check。
- `dependency-decision/with_skill/grading.json` 的 evidence 含未 escape 的雙引號，靜態看來不是有效 JSON，會妨礙機器重播。
- timing 值是整數化數字，檔案沒有記錄採集來源；本輪無法確認其為 API usage 實值、估計值或手填值。

**判定：** 可視為探索性案例，不應作為「skill 帶來 +56%」的 promotion 證據。

### Iteration 2–3

**可見證據：** benchmark Markdown 聲稱 pass rate 維持 100%，token 與時間下降。

**限制：** 沒有對應 `benchmark.json`；報告未保存足以重播的模型設定、原始 trace 與 grader provenance。Iteration 3 還直接聲稱「觸發準確性提升」，但該 workspace 沒有 discovery eval。

**判定：** 屬未充分佐證的歷史敘述，不能與後續自動 benchmark 合併成時間序列。

### Iteration 4–6

- Iteration 4：三案都是 HTTP 403；這是 provider/auth/access 類失敗，不是 skill 品質分數。
- Iteration 5：只有不完整的 `api-integration` 目錄，沒有完整 benchmark。
- Iteration 6：1/3；`event-bridge` 是 HTTP 500；`api-integration` 同時有產品規則問題與 test collection failure；`dependency-decision` 通過。

**判定：** Iteration 4–6 顯示 harness 與 provider 可用性不足。把這些輪次直接解讀成 skill 退步或改善會混淆 treatment effect 與 infrastructure effect。

## 外部研究共識

### 1. Skill 評估要同時測 discovery 與 output quality

Agent Skills 官方將 description optimization 與 output evaluation 分成兩套流程：前者測 should/should-not trigger、重複執行及 train/validation；後者以 realistic prompts、expected output、assertions、with/without baseline、human review 與完整 workspace 反覆改善。[Description optimization](https://agentskills.io/skill-creation/optimizing-descriptions)；[Output quality evaluation](https://agentskills.io/skill-creation/evaluating-skills)

### 2. 評估 agent 時要保存 trial、trace、outcome 與 grader

Anthropic 的 agent eval 方法把 task、trial、grader、transcript、outcome、evaluation harness 分開定義；同一 task 需要多 trials，因為 agent 行為會變動。coding agent 應優先用 deterministic tests 驗證 outcome，再用 model grader 補充難以程式化的品質，且 model grader 要以人工評分校準。[Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)

### 3. 隔離環境與失敗分類是有效性的前提

Anthropic 指出 shared files、cache、資源耗盡與其他殘留狀態會造成 correlated failures，也可能不公平地提高分數；每個 trial 應從乾淨環境開始。該文也建議先驗證 reference solution 可通過 graders，並閱讀 transcripts 判斷失敗是否公平。[Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)

### 4. 單一平均分數不足以支持比較

Anthropic 的統計研究建議報告 standard error／confidence interval、對同一題做重複採樣，並利用 paired differences 比較同一組題上的系統差異；若題目共享模板或情境，還要考慮 clustered dependence。[A statistical approach to model evaluations](https://www.anthropic.com/research/statistical-approach-to-model-evals)

### 5. Prompt robustness 與 contamination 需要專門設計

PromptRobust 對 character、word、sentence、semantic 層級的語義保持擾動進行測試，顯示 prompt 輕微變化可能改變模型表現；這支持加入 typo、同義改寫、語序、語言與長上下文變體，而不是反覆使用三個固定 prompt。[PromptRobust paper](https://arxiv.org/abs/2306.04528) PromptBench 官方專案也把 adversarial prompt、dynamic evaluation 與 contamination mitigation 納入框架。[PromptBench project](https://github.com/microsoft/promptbench)

DyVal 直接針對靜態 benchmark 可能遭訓練資料污染與固定難度的問題，提出可控難度的動態生成評估。[DyVal paper](https://arxiv.org/abs/2309.17167) 對本專案而言，不必照搬其 reasoning graph；可採同一 integration schema 動態改名、改欄位、改 failure mode 與改 runtime，產生 refiner 未見過但結構等價的案例。

### 6. Agent benchmark 應涵蓋多環境與多輪 outcome

AgentBench 以多個互動環境評估 agent，並公開 dev/test split 與執行框架；它強調 agent 問題不只是單輪文字品質，還包括 multi-turn reasoning、decision making 與 instruction following。[AgentBench paper](https://arxiv.org/abs/2308.03688)；[AgentBench project](https://github.com/THUDM/AgentBench) `glue-coding` 若宣稱治理實作行為，至少要評估 agent 對 repo、package manager、測試與外部介面的完整 trajectory，而不只是一次 JSON 產碼。

## evolve.py 問題

### P0 級風險

#### 1. 失敗後直接覆寫主 `skill.md`

`main()` 只要 `failures` 非空，就呼叫 `refine_skill()` 並直接寫入 `SKILL_MD_PATH`。沒有：

- infrastructure quarantine；
- held-out 驗證；
- schema/frontmatter validation；
- candidate diff review；
- atomic write／rollback；
- human approval；
- promotion gate。

更嚴重的是，benchmark Markdown 在覆寫後才重新讀 `skill.md` 計算 `Skill Length`。因此報告的結果來自舊 skill，長度卻可能是新 candidate，artifact association 錯誤。

#### 2. Infrastructure failure 會進入 refiner

generation exception、HTTP 500、test failure 全部加入同一 `failures`。Iteration 6 的 HTTP 500 便被送進 refiner；這會誘導 refiner 修改 prompt 來「修」provider outage。

#### 3. Sandbox 沒有隔離

`setup_sandbox()` 以 eval name 建立固定目錄，不會在 trial 前清空。它只有在 `node_modules` 不存在時才執行 `npm install`，而安裝失敗只列印、不 fail fast。

workspace 現有靜態狀態顯示：

- sandbox `package.json` 已被 Iteration 6 candidate 覆寫；
- `package-lock.json` 仍屬 template 的舊 dependency set；
- `node_modules` 因已存在而會跳過安裝；
- candidate 要求 `node-fetch`、OpenTelemetry、Redis 等套件，但舊 lockfile 根節點只記錄 Zod；
- candidate 也能改寫 `scripts.test`、TypeScript 設定與測試檔，等於被測系統可修改自己的 grader surface。

這些差異足以造成 test collection／module resolution 問題，但本輪未執行測試，不能斷言 Iteration 6 的唯一根因。

### P1 級風險

#### 4. Baseline 已從自動流程消失

目前 `run_evaluation()` 只建立 `with_skill/outputs`。Iteration 1 的 without-skill 結構不是現行 script 產生，之後的 candidate 無法與 no-skill 或 previous release 做同條件比較。

#### 5. 沒有 held-out split

每次 refiner 都看到相同三個 prompt、expected output、violations 與 critic comments；下一輪又在原題上評分。這是直接的 benchmark overfitting 路徑。

#### 6. 同模型多重角色

runner、critic、refiner 共用 provider/model。沒有 blind judge、異質 judge、human calibration 或 judge disagreement。這會放大 correlated bias。

#### 7. Critic 規則硬編碼且缺乏條件

critic 固定要求 schema validation、resilience、distributed idempotency、PII redaction 等，但 task 是否具備對應邊界或 state-changing operation 並未結構化標記。PDF 案例由 critic 臨場判斷 circuit breaker 不適用，說明目前 gate 依賴 judge 自行補條件，而不是可重現的 policy matrix。

#### 8. 所有 references 全量載入

這既破壞 progressive disclosure，也可能把評分 rubric、歷史規則與 task 無關材料洩漏給 runner，造成 treatment 與 production runtime 不一致。

#### 9. Reproducibility manifest 不完整

OpenAI-compatible 路徑固定 temperature 0.2；Gemini 路徑沒有顯式 temperature。兩者都沒有 seed、top-p、API/model revision、harness version、OS、Python、Node、npm、lockfile hash、skill hash、prompt hash、reference load trace、trial index與完整 transcript。

#### 10. 統計與計時定義不足

每 task 只有一個 sample。`duration` 只量 generation call，不含 sandbox、tests 與 audit；generation exception 又被記成 0 秒。summary 因此不是 end-to-end latency，也可能被失敗案例向下拉低。

#### 11. Test log 可能遺失關鍵資料

critic 收到的是 `test_log or test_err`。只要 stdout 非空，stderr 即不會傳入；原始 command、exit code、環境與完整雙 stream 也未保存為 artifact。

## 建議評估架構

### A. 四層 eval suite

#### Layer 0：Static conformance

目的：在花費模型成本前排除 package 錯誤。

- 驗證目錄名、`SKILL.md` 大小寫、YAML、必要欄位、name-parent match、description 長度。
- 驗證 relative references、懸空路徑、重複內容與 runtime adapter hash。
- canonical skill 不通過時直接 BLOCKED，不啟動 evolution。

#### Layer 1：Discovery eval

資料分成：

- should-trigger：直接 integration、隱含 adapter、事件橋接、依賴採用決策；
- should-not-trigger：API 文件解釋、純演算法、既有 adapter 閱讀、無外部邊界的 business logic；
- near-miss：包含 `API`、`package.json`、`connect` 等字詞但不需要 glue-coding 治理；
- robustness variants：繁簡中文、英文、typo、口語、長上下文、同義改寫。

每個 query 在真實 runtime 中執行多次，保存是否載入 `SKILL.md` 的 trace。報告 confusion matrix、precision、recall、F1、false-positive rate 與 trial-level variance。description optimization 只可查看 train failures；validation 不得送入 refiner；final test 在 promotion 時解封。[Optimizing skill descriptions](https://agentskills.io/skill-creation/optimizing-descriptions)

#### Layer 2：Behavior uplift eval

每個 task 使用 paired configurations：

1. `no_skill`
2. `current_release`
3. `candidate`

三組必須共用同一 task instance、runner model revision、sampling settings、乾淨 image、固定 harness tests 與資源限制。測試至少包含：

- schema mapping 與 invalid input；
- dependency decision，含「應採依賴」與「不應採依賴」；
- event bridge，含 idempotency／replay；
- sync/local transformation，不應強加 Redis／circuit breaker；
- non-idempotent external call，不應盲目 retry；
- existing project 已有 library，應復用而非再加 dependency；
- license/security facts 無法查證時，應標示未知而非捏造；
- user 明確限制不可安裝／不可連網時的條件治理。

評分以 outcome 為主，不獎勵說出「Glue Coding」字樣。

#### Layer 3：Robustness 與 cross-runtime

- 對 held-out task 產生語義等價擾動；
- 使用不同 schema 名、協定、語言與專案布局；
- 至少覆蓋兩個不同模型家族與目標 runtime；
- 比較 canonical Agent Skills runtime 與 legacy adapter 的 discovery／behavior parity；
- 定期加入新案例，避免固定三題飽和與污染。

### B. Grader 分層

| 層級 | 適用項目 | 要求 |
|---|---|---|
| Deterministic | YAML/schema、檔案、AST、imports、tests、state change、lockfile、license allowlist | 固定 harness；candidate 不可覆寫 grader |
| Policy | 哪些 controls 應適用、是否過度治理、是否符合 task constraints | task metadata 先定義 conditions，再執行規則 |
| LLM judge | 可維護性、解釋品質、dependency trade-off、整體有用性 | 與 runner 分離、blind、順序交換、可回 `UNKNOWN` |
| Human/SME | gold rubric、judge 校準、爭議案例、promotion spot-check | 保存 reviewer 與 disagreement resolution |

對 pairwise LLM judge 應隱藏 variant identity，交換 A/B 位置並重評；如果判決隨位置改變，標記 judge instability，而不是直接計入 candidate 勝負。這與 position-bias 研究的 swap 方法一致。[Systematic position-bias study](https://arxiv.org/html/2406.07791)

### C. Failure taxonomy

建議每個 trial 只能落入一個 primary failure class，並可附 secondary tags：

| 類別 | 例子 | 是否進 refiner |
|---|---|---|
| `INFRA_PROVIDER_AUTH` | HTTP 401/403 | 否 |
| `INFRA_PROVIDER_5XX` | HTTP 500/502/503 | 否 |
| `INFRA_RATE_LIMIT` | HTTP 429 | 否 |
| `INFRA_NETWORK` | DNS、TLS、timeout | 否 |
| `HARNESS_SETUP` | install、image、lockfile、missing executable | 否 |
| `HARNESS_COLLECTION` | 0 tests collected、grader import error | 否；先修 harness |
| `RUNNER_PROTOCOL` | JSON 無法解析、缺 files | 可，需達到重試上限後 |
| `PRODUCT_CORRECTNESS` | deterministic outcome/test fail | 是 |
| `POLICY_UNDERAPPLY` | 缺必要治理 | 是 |
| `POLICY_OVERAPPLY` | 無條件加入 Redis、retry、circuit breaker | 是 |
| `JUDGE_ERROR` | invalid JSON、UNKNOWN、order inconsistency | 否；重評或人工 |

Infrastructure failure 應從 behavior denominator 分離，同時獨立報告 infrastructure success rate。只有可歸因於 candidate behavior 的失敗可以進 refiner。

### D. 建議資料結構

```json
{
  "run_id": "immutable-id",
  "task_id": "event-bridge-017",
  "split": "train|validation|test",
  "variant": "no_skill|current_release|candidate",
  "trial": 1,
  "skill": {
    "content_hash": "sha256:...",
    "source_revision": "...",
    "runtime": "...",
    "loaded": true,
    "loaded_resources": []
  },
  "runner": {
    "provider": "...",
    "model_revision": "...",
    "temperature": 0,
    "top_p": 1,
    "seed": null,
    "harness_version": "..."
  },
  "environment": {
    "image_digest": "...",
    "os": "...",
    "node": "...",
    "npm": "...",
    "lockfile_hash": "..."
  },
  "artifacts": {
    "prompt_hash": "sha256:...",
    "transcript": "...",
    "output_manifest": "...",
    "stdout": "...",
    "stderr": "..."
  },
  "grades": [],
  "failure": {
    "primary_class": null,
    "retryable": false
  },
  "metrics": {
    "input_tokens": 0,
    "output_tokens": 0,
    "cost": null,
    "end_to_end_ms": 0
  }
}
```

`seed: null` 應表示 provider 不支援或未提供，不能假裝 deterministic。所有 prompts、skill、reference、grader 與 environment 以 hash 關聯，避免 benchmark 結果與覆寫後的新 skill 混在一起。

### E. Train／held-out split 與演化流程

1. **Train**：refiner 可看 prompts、traces、產品失敗與人工 feedback。
2. **Validation**：用於選 candidate；refiner 不得看逐題答案，只接收 aggregate gate 結果。
3. **Sealed test**：只在 promotion candidate 上執行，結果不可回灌同一輪。
4. **Regression bank**：曾在 production／人工 review 出現的重大問題；保持接近全通過。
5. **Dynamic canary**：每輪從 schema／failure-mode generator 產生新案例，完成後封存，降低固定 benchmark 污染。

如果 test 失敗，不應立刻把 test 題送回 refiner；應先將 candidate 淘汰，下一輪再由不同 train case 表達同一 capability。這可避免把 sealed test 逐步洩漏成 train。

### F. Promotion gate

只有全部條件成立才允許把 candidate 取代 current release：

1. **Spec gate：** canonical Agent Skills validation 全通過，runtime adapters 與 content hash 對齊。
2. **Infrastructure gate：** eval harness health 達到事先約定 SLO；infra failures 不得偽裝成 behavior failures。
3. **Discovery gate：** held-out precision、recall 與 false-positive rate 均不劣於 current release；區間下界符合事先訂定門檻。
4. **Behavior gate：** critical deterministic tests 無回歸；candidate 對 current release 的 paired held-out delta 非負，目標 capability 有正向證據。
5. **Conditional-governance gate：** required-control omission 與 unnecessary-control rate 都在門檻內。
6. **Robustness gate：** 至少兩個模型家族、目標 runtimes 與 prompt perturbations 沒有重大回歸。
7. **Judge gate：** LLM judge 已對人工 gold subset 校準；高 disagreement／order instability 案例由人工裁決。
8. **Change-control gate：** candidate 只寫候選 artifact，經 human review 才 atomic promotion；失敗時 current release 不變。

門檻數字應先依產品風險與 pilot variance 設定，不能從目前三題單次結果反推。本報告不主張任何尚未量測的固定百分比。

## P0 / P1 / P2 Roadmap

### P0：停止產生誤導證據

- 建立 `glue-coding/SKILL.md` canonical package，修正 `name`、YAML 與 parent-directory match。
- 將 `skill.md` 視為 legacy source 或淘汰；不得再有兩個人工維護來源。
- 停止 `evolve.py` 直接覆寫主 skill，只輸出 immutable candidate。
- 建立 failure taxonomy；403/429/5xx/network/install/test collection 不進 refiner。
- 每 trial 使用全新 temp directory/container；固定 read-only harness tests，candidate 不可覆寫。
- 恢復 `no_skill` 與 `current_release` paired baseline。
- 保存完整 manifest、stdout/stderr、exit code、prompt/skill hash 與 model revision。
- 新增 runtime discovery eval，至少含等量 should-trigger、near-miss should-not-trigger。

### P1：建立可用的 promotion 證據

- 擴充 task bank，加入條件治理正反例與實際 repo 任務。
- 固定 train/validation/sealed-test split；refiner 只能看 train。
- 每 task 多次 trials；報告 paired delta、variance 與 confidence interval。
- runner、critic、refiner 使用分離角色；subjective judge 與 runner 至少不同模型家族。
- deterministic、policy、LLM、human grader 分層。
- 建立 reference solution 與 harness self-test，先證明題目可解且 grader 可用。
- 以人工 gold subset 量測 judge agreement、order consistency 與 UNKNOWN rate。
- 建立明確 promotion gate 與 rollback artifact。

### P2：降低長期過擬合與 runtime 漂移

- 加入 dynamic schema/failure-mode canary 與 PromptRobust 類語義保持擾動。
- 建立跨 runtime 安裝矩陣與 adapter conformance tests。
- 按模型升級、runtime 升級重新跑 frozen regression 與 fresh capability suite。
- 監測 train-validation gap、static-dynamic gap 與 cross-model variance。
- 讓 production failure 經人工去識別、分類後進 regression bank；避免直接把原始事故 prompt 洩漏給 refiner。
- 定期重審 dependency/security references，把時效性數據移出常駐 prompt，改由當次查證與 evidence artifact 支撐。

## 成功指標

| 指標 | 定義 | 用途 |
|---|---|---|
| Spec conformance | canonical validator 通過率、懸空 reference 數 | 確保可攜格式 |
| Discovery precision / recall | runtime 實際 load trace 對 gold label | 防漏觸發與誤觸發 |
| Discovery FPR | should-not-trigger 中載入比例 | 衡量 FORCE TRIGGER 副作用 |
| Paired behavior uplift | candidate − current/no-skill，同 task/trial 配對 | 證明技能增益 |
| Critical regression count | deterministic critical checks 退步數 | promotion hard gate |
| Under-application rate | 必要 control 缺失比例 | 治理有效性 |
| Over-application rate | 不適用時強加 control 比例 | 條件治理品質 |
| Trial variance | 同 task 重複執行的離散程度 | 判斷 flaky behavior |
| Confidence interval | 對 paired delta／rates 報告區間 | 防止把噪音當改善 |
| Infrastructure success rate | 可完成 runner+harness+grader 的 trials 比例 | 與產品能力分離 |
| Reproducibility completeness | manifest 必填欄位與 artifact hash 完整率 | 支援重播與稽核 |
| Judge-human agreement | gold subset 上的一致率與 disagreement | 校準 LLM judge |
| Order consistency | A/B swap 後維持同一判決的比例 | 偵測 position bias |
| Train-validation gap | train 與 held-out 指標差 | 偵測過擬合 |
| Static-dynamic gap | 固定題與 fresh canary 差異 | 偵測 contamination／memorization |
| Cross-model/runtime spread | 不同 runner/runtime 的效果差異 | 評估可攜性 |
| Cost/latency delta | 完整 end-to-end token、cost、latency 差 | 評估技能效益代價 |

對非決定性 agent，應同時報告 per-trial success、pass@1 與一致性導向的指標；不可用「三條 assertion 全通過」冒充「三次獨立 trial」。Anthropic 的 agent eval 方法對 trial 與 pass@k／pass^k 做了明確區分。[Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)

## 限制

1. 本輪沒有執行任何本機程式、測試或 installer；sandbox mismatch 與 test collection 的因果關係仍待乾淨環境重現。
2. 沒有取得 API provider 的 server-side request logs，因此無法判斷 HTTP 500 的實際原因。
3. Iteration 1–3 的 provenance 不完整；本報告只能評估檔案中可見的證據，不能判定歷史數據是否手工產生或由舊版 harness 產生。
4. 本輪沒有量測 token count、description trigger rate、judge-human agreement 或跨 runtime 行為；相關門檻均需 pilot 後制定。
5. Agent Skills 與 provider/runtime 仍會演進；promotion manifest 必須記錄規範、runtime 與模型版本，避免把後續漂移誤判成 skill regression。
6. 本報告分析的是評估方法，不代表 repo 中每一條 security、license 或 dependency policy 都已獲產品、法務或 SRE 核准。

## Sources

### Agent Skills 與 Anthropic 官方來源

- [Agent Skills Specification](https://agentskills.io/specification)
- [Optimizing skill descriptions](https://agentskills.io/skill-creation/optimizing-descriptions)
- [Best practices for skill creators](https://agentskills.io/skill-creation/best-practices)
- [Evaluating skill output quality](https://agentskills.io/skill-creation/evaluating-skills)
- [Equipping agents for the real world with Agent Skills](https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills)
- [Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)
- [A statistical approach to model evaluations](https://www.anthropic.com/research/statistical-approach-to-model-evals)

### 原始論文與官方專案

- [PromptRobust: Towards Evaluating the Robustness of Large Language Models on Adversarial Prompts](https://arxiv.org/abs/2306.04528)
- [PromptBench official project](https://github.com/microsoft/promptbench)
- [DyVal: Dynamic Evaluation of Large Language Models for Reasoning Tasks](https://arxiv.org/abs/2309.17167)
- [AgentBench: Evaluating LLMs as Agents](https://arxiv.org/abs/2308.03688)
- [AgentBench official project](https://github.com/THUDM/AgentBench)
- [Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena](https://arxiv.org/abs/2306.05685)
- [Judging the Judges: A Systematic Study of Position Bias in LLM-as-a-Judge](https://arxiv.org/html/2406.07791)

外部內容均以改寫摘要呈現。Content was rephrased for compliance with licensing restrictions.
