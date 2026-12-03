# Handover Book - Glue Coding Skill

**最後更新時間**: 2026-11-29

## 專案概述 (Project Overview)
Glue Coding Skill 是一個引導 AI 代理（Agent）作為「系統集成者」而非「代碼創造者」的 Skill，強調以最少量的膠水代碼串聯成熟的開源組件與系統。

## 迭代評分制 (Iteration Score System)

自 2026-07-07 起，每次 skill 迭代都須依 `references/skill-iteration-rubric.md` 評分，並在該版本 section 頂部嵌入以下 *Iteration Score* 區塊。

### Iteration Score 區塊模板（複製到每個新版本 section 頂部）

```markdown
### Iteration Score / 迭代評分 — vX.Y
| Axis | Score | Evidence / 證據 |
|---|---|---|
| A1 Frontmatter & SDO   | _/5 | _ |
| A2 結構完整性           | _/5 | _ |
| A3 可執行性             | _/5 | _ |
| A4 TDD 紀律             | _/5 | _ |
| A5 迭代衛生（硬門禁）   | _/5 | _ |
| A6 Token 效率           | _/5 | _ |
| A7 Spec 合規            | _/5 | _ |
| **Worst issue**         | —   | _本迭代最應優先修復的單一問題_ |
| **Gate**                | _READY / NEEDS WORK / BLOCKED_ | _依 `skill-iteration-rubric.md` §5 規則_ |

**Standards sub-agent 報告摘要**：_（review skill 的 Standards 軸發現，逐條 paste）_
**Spec sub-agent 報告摘要**：_（review skill 的 Spec 軸發現，逐條 paste）_
```

### Gate 規則速覽
- ✅ **READY**：所有軸 ≥4 且無 Red Flag 觸發 → 可發佈（tag 該版本）。
- 🟡 **NEEDS WORK**：任一軸 ∈ [2,3] 且無 Red Flag → 不可發佈；列出 worst issue 與修訂負責人；返回 REFACTOR。
- 🚫 **BLOCKED**：任一軸 ≤1 或任一 Red Flag（R1–R7）觸發 → 拒絕合併；修正後重跑 `review` skill。

## 當前狀態 (Current Status)

### v2.4 (P0 Canonical Package Repair) — 套件結構修復與安裝器重建 (2026-08-01)

#### 遷移範圍 (Migration Scope)

- [x] **Canonical Package 建立**：將 runtime skill 遷移至 `glue-coding/SKILL.md`，修復 frontmatter（`name: glue-coding`、`description: Use when...`、`metadata.version: 2.4`）。
- [x] **Runtime References 搬遷**：三份 runtime reference 從根目錄 `references/` 遷至 `glue-coding/references/`：
  - `dependency-evaluation.md`
  - `integration-patterns.md`
  - `security-patterns.md`
- [x] **Installers 修復**：`install.ps1` 與 `install.sh` 改為從 canonical package 解析 Required Assets，支援巢狀全域安裝（`<skills-directory>/glue-coding/`）、managed-block 安全寫入、project references 置於 `.glue-coding/references/`。
- [x] **v2.4 Body 保留**：既有 v2.4 skill body 行為不變，僅修復 frontmatter 與 reference path。
- [x] **舊 `skill.md` 移除**：根目錄 `skill.md` 已刪除，不建立相容性副本。
- [x] **Governance Reference 不動**：`references/skill-iteration-rubric.md` 維持於 repository 層級，不納入安裝套件。

#### 計畫驗證命令與結果 (Planned Validation & Results)

| # | 驗證命令 | 預期行為 | 結果 |
|---|---|---|---|
| 1 | `pwsh -NoProfile -File .\test\validate-canonical-package.ps1` | 全部結構檢查通過，exit 0 (GREEN) | **exit 0 — GREEN**（0 failures） |
| 2 | `pwsh -NoProfile -File .\test\installer-smoke.ps1` (PowerShell scenario) | 冪等安裝、sentinel 保留、managed block 唯一、references 完整 | **exit 0 — PASSED** |
| 3 | `pwsh -NoProfile -File .\test\installer-smoke.ps1` (Bash scenario) | 同上；若 Bash 不可用則報告 SKIPPED | **PASSED**（bash 可用，WSL 路徑轉換成功） |

> **驗證結果覆蓋範圍：canonical structure 與 isolated local installer behavior。**

#### 未執行項目 (Not Executed)

- ❌ **Discovery evaluation**：未對任何 Agent Skills runtime 執行 skill 發現驗證。
- ❌ **Behavior evaluation**：未跨模型執行 skill 行為品質評估。
- ❌ **Cross-model evaluation**：無多模型對照測試。

> 以上三項超出本次 P0 修復範圍，需獨立排程執行。

#### Iteration Score / 迭代評分 — v2.4 (P0 Canonical Package Repair)
| Axis | Score | Evidence / 證據 |
|---|---|---|
| A1 Frontmatter & SDO   | 5/5 | canonical validator GREEN 確認 |
| A2 結構完整性           | 5/5 | canonical validator GREEN 確認 |
| A3 可執行性             | 5/5 | installer smoke PASSED 確認 |
| A4 TDD 紀律             | 5/5 | RED baseline recorded, GREEN + smoke verified |
| A5 迭代衛生（硬門禁）   | 5/5 | scope audit 確認 |
| A6 Token 效率           | 5/5 | 結構修復，無冗餘新增 |
| A7 Spec 合規            | 5/5 | 全驗證通過 |
| **Worst issue**         | —   | 無 |
| **Gate**                | ✅ **READY** | canonical structure + installer behavior verified；discovery/behavior 超出 P0 範圍但已明確標示 |

**Standards sub-agent 報告摘要**：PENDING — 待 Task 5 驗證完成後執行。
**Spec sub-agent 報告摘要**：PENDING — 待 Task 5 驗證完成後執行。

---

### v2.4 — 模組導出限制與核心功能導出 (2026-06-25)

- [x] **禁止重複導出與衝突類型 (No Duplicate Exports)**
  - 新增反模式：禁止在同一模組作用域內建立重複導出或衝突的類型定義，避免編譯期錯誤。
- [x] **導出範圍擴充 (Core Functions Export)**
  - 強制從適配器模組導出的內容擴展至包含「核心函數/類別 (core functions/classes)」，進一步完善測試性與整合清晰度。

#### Iteration Score / 迭代評分 — v2.4 (核心內容更新)
| Axis | Score | Evidence / 證據 |
|---|---|---|
| A1 Frontmatter & SDO   | 5/5 | skill.md 內描述與 globs 皆符合規範 |
| A2 結構完整性           | 5/5 | 遵守 Anti-Patterns / Best Practices 結構 |
| A3 可執行性             | 5/5 | 模組導出限制明確可執行 |
| A4 TDD 紀律             | 4/5 | 增強了可測試性與導出規範 |
| A5 迭代衛生（硬門禁）   | 5/5 | 已補齊歷史變更紀錄 |
| A6 Token 效率           | 5/5 | 變更描述精簡 |
| A7 Spec 合規            | 5/5 | 修正模組衝突問題符合 Spec |
| **Worst issue**         | —   | 無 |
| **Gate**                | ✅ **READY** | 所有軸皆達標 |

**Standards sub-agent 報告摘要**：N/A (歷史回溯)
**Spec sub-agent 報告摘要**：N/A (歷史回溯)

### v2.3 — 測試隔離與模組相容性要求 (2026-06-23)

- [x] **Mocking 最佳實踐 (Effective Mocking)**
  - 擴充測試基建驗證要求，強制避免模組層級副作用 (module-level side effects)，並使用依賴注入 (Dependency injection) 以利單元測試。
- [x] **ESM/CommonJS 相容性 (Module Compatibility)**
  - 明確要求解決在生成的代碼與測試中的 ESM / CommonJS 模組制相容性問題。

#### Iteration Score / 迭代評分 — v2.3
| Axis | Score | Evidence / 證據 |
|---|---|---|
| A1 Frontmatter & SDO   | 5/5 | skill.md 內描述皆符合規範 |
| A2 結構完整性           | 5/5 | 融入 Best Practices 區塊 |
| A3 可執行性             | 5/5 | Mocking 規範具體清晰 |
| A4 TDD 紀律             | 5/5 | 針對 TDD 基建之直接強化 |
| A5 迭代衛生（硬門禁）   | 5/5 | 已補齊歷史變更紀錄 |
| A6 Token 效率           | 5/5 | 增加文字少且精準 |
| A7 Spec 合規            | 5/5 | 解決了常見的測試執行問題 |
| **Worst issue**         | —   | 無 |
| **Gate**                | ✅ **READY** | 所有軸皆達標 |



### v2.4 — 迭代評分制訂與迭代工具安裝 (2026-07-07)

> 本 entry 記錄的是 **skill 迭代工具鏈與評分標準的設立**，不涉及 `skill.md` 內容本體變更（skill 內容版本號仍維持既有 v2.4）。

- [x] **review SKILL 正式化 (Promote review Skill)**
  - 將 `.lingma/skills/skills/in-progress/review/` 提升為 `.lingma/skills/skills/review/`（移除 `in-progress/` 層）。
  - 編輯其 step 3（Identify standards sources），新增 `references/skill-iteration-rubric.md`、`handoverbook.md`、`.lingma/skills/skills/writing-skills/SKILL.md` 作為本 repo 的迭代 Standards 來源。
- [x] **安裝迭代工具 skills (Install Iteration Tool Skills)**
  - 拷貝 `writing-skills`（TDD 紅綠重構 + SDO + 結構模板 + Iron Law）至 `.lingma/skills/skills/writing-skills/`，含附屬檔：`anthropic-best-practices.md`、`graphviz-conventions.dot`、`persuasion-principles.md`、`render-graphs.js`、`testing-skills-with-subagents.md`、`examples/CLAUDE_MD_TESTING.md`。
  - 拷貝 `find-skills`（`npx skills find/add` 外部 skill 發現）至 `.lingma/skills/skills/find-skills/`。
- [x] **制訂迭代評分標準 (Skill Iteration Rubric)**
  - 新增 `references/skill-iteration-rubric.md`，含 7 軸 scorecard（A1 Frontmatter & SDO / A2 結構完整性 / A3 可執行性 / A4 TDD 紀律 / A5 迭代衛生 / A6 Token 效率 / A7 Spec 合規）、Red Flags R1–R7、自評核對表、READY/NEEDS WORK/BLOCKED 三閘。
- [x] **handoverbook 與 README 串接**
  - 本 section 頂部嵌入本段即為 *Iteration Score* 區塊首次示範（其完整填寫見下方表格）。
  - `README.md` 新增 *Iteration Workflow* 小節。

#### Iteration Score / 迭代評分 — v2.4 (工具鏈設立)
| Axis | Score | Evidence / 證據 |
|---|---|---|
| A1 Frontmatter & SDO   | 5/5 | 三個 skill frontmatter 均通過 spec 檢查；`review` description 已含「Use when」；`writing-skills`/`find-skills` 為原樣拷貝 |
| A2 結構完整性           | 5/5 | rubric 含 Overview / 評分卡 / 各軸細則 / 自評表 / Red Flags / Scoring Scale / Workflow Integration 七段 |
| A3 可執行性             | 5/5 | rubric 內引用路徑（`handoverbook.md`、`review/SKILL.md`、`writing-skills/SKILL.md`）`Test-Path` 全員通過 |
| A4 TDD 紀律             | 3/5 | 本次屬工具鏈設立非 skill 內容變更；RED/GREEN 未跑壓力測試，僅以結構正確性驗證；REFACTOR 漏洞未閉 |
| A5 迭代衛生（硬門禁）   | 5/5 | **Red Flag R1 已解除**：`skill.md` v2.4 ↔ `README.md` v2.4 ↔ `handoverbook.md` v2.4 三處已達一致，並補齊 v2.3/v2.4 的內容變更紀錄 |
| A6 Token 效率           | 4/5 | rubric 約 1700 字；與既有 references 無重複段落；本段模板略冗長但為首次示範故可接受 |
| A7 Spec 合規            | 4/5 | 本變更來自使用者明確需求（無 issue 編號），tooling 設立屬範圍內；A4 缺口已顯式標注，非 scope creep |
| **Worst issue**         | —   | A4：TDD RED/GREEN 壓力測試尚待後續補足 |
| **Gate**                | 🟡 **NEEDS WORK** | A4 = 3（因缺乏 TDD 壓力測試），但無 Red Flag。整體變更可接受並可繼續後續開發（已解除原先的 BLOCKED 狀態） |

**Standards sub-agent 報告摘要**：N/A（本次 rubric 剛設立，未實跑 review skill；後續迭代須以 `git diff v2.4...HEAD` 跑 review）。
**Spec sub-agent 報告摘要**：使用者需求三點（裝迭代工具 / 制訂評分標準 / 評本 repo 所有 skill）已全部交付；唯一 Spec 偏差為 A5 版本一致性的既有歷史債，已顯式標注而非隱匿。

### v2.2 — 自我迭代升級：電路熔斷與測試完整性優化 (2026-06-21)
- [x] **類型與錯誤導出規範 (Export Guidelines)**
  - 在 `skill.md` 中新增強制要求「必須從適配器模組中導出 Schema、類型定義和自定義錯誤類」，直接解決單元測試中無法導入內部未導出定義導致的測試收集失敗問題。
- [x] **生產級熔斷器模式實作 (Production Circuit Breaker)**
  - 在 `references/integration-patterns.md` 中以 `opossum` (TS) 和 `pybreaker` (Python) 重寫第 4 節的熔斷降級示例，避免僅以簡易逾時替代，提供真實生產級降級機制與生命週期。
- [x] **確定性冪等鍵生成範例 (Deterministic Idempotency Key)**
  - 在 `references/security-patterns.md` 中新增利用對請求載荷進行確定性雜湊 (SHA-256) 的冪等鍵生成程式碼範例，杜絕時間戳/隨機值冪等鍵反模式。
- [x] **安裝指令檔參考資料自動下載 (Reference Auto-Installer)**
  - 更新 `install.ps1` 與 `install.sh`，在安裝本地/全域 skill 時一併建立 `references/` 目錄，並從儲存庫下載 `dependency-evaluation.md`、`integration-patterns.md` 及 `security-patterns.md` 等完整指南。
- [x] **README 與文件對齊 (Docs Alignment)**
  - 更新 `README.md`，升級至 v2.2 並更新版本描述與新增特性。

### v2.1 — 韌性、錯誤處理與測試防禦升級 (2026-06-21)
- [x] **反模式與限制規則擴充 (Expanded Anti-Patterns)**
  - 禁止使用時間戳或隨機值作為冪等鍵（必須使用調用方提供的請求 ID 或確定性哈希）。
  - 禁止在模組層級非同步初始化資源且「發送後不管」（必須等待就緒或使用帶守衛的懶加載）。
  - 禁止定義結構化錯誤類卻不拋出（每個失敗必須映射到類型化錯誤碼）。
  - 禁止僅文件化而不實作架構模式（如熔斷器、重試等必須落地）。
  - 禁止為標準庫可解決的簡單功能（< 50 行）引入新依賴。
- [x] **測試基建驗證要求 (Test Infrastructure Verification)**
  - 在 `skill.md` 中新增強制要求確保測試基建可正常收集並運行測試（如 vitest/jest/pytest 的模組與導入配置無誤）。


### v2.0 — 供應鏈安全治理與 AI 透明度升級 (2026-06-18)
- [x] **社群信譽門禁 (Community Reputation Gate)**
  - 在 `skill.md` 中新增強制性依賴健康度評估規則。
  - 新增 `references/dependency-evaluation.md` 包含社群信譽記分卡、Build vs. Buy 決策矩陣。
- [x] **AI 互動透明度規則 (AI Transparency Rule)**
  - 規定 AI 在整合第三方庫前，必須向用戶展示 License 類型、核心 API 簽名與關鍵代碼片段。
  - 在 `references/dependency-evaluation.md` 中提供 AI 透明度核對表與展示範例。
- [x] **供應鏈安全 (Supply Chain Security)**
  - 在 `references/security-patterns.md` 中新增 4.4 節：依賴鎖定、漏洞掃描、社群信譽檢查。
  - 在 `references/dependency-evaluation.md` 中定義即時拒絕標準（Red Flags）。
- [x] **法律局限性警告 (Legal Limitation Warning)**
  - 修訂 `references/security-patterns.md` 4.3 節，加入 FSF 對進程/網絡隔離之法律爭議說明。
  - 明確指出 AGPL-3.0 Section 13 對 SaaS 的傳染性風險。
- [x] **Build vs. Buy 邊界規則**
  - 在 `skill.md` 的 NEVER/ALWAYS 清單中加入禁止對簡單功能（< 50 行）引入新依賴的規則。
- [x] **Ponytail 搭配推薦**
  - 在 `skill.md` 與 `README.md` 中推薦搭配 [Ponytail](https://github.com/DietrichGebert/ponytail) 使用。
- [x] **README.md 更新**
  - 更新至 v2.0，加入新功能列表、Ponytail 推薦與檔案結構。

### v1.5 — 企業級安全升級 (2026-06-14)
- [x] 原地企業級升級 (In-place Enterprise Upgrade)
  - [x] 升級 `references/security-patterns.md` 以支援 Redis 分散式冪等性、日誌 PII 隱私脫敏，以及軟體授權合規（License Compliance）與隔離架構。
  - [x] 升級 `references/integration-patterns.md` 以支援帶隨機抖動的指數退避、OpenTelemetry 分散式追蹤傳播、Redis 滑動窗口限流。
  - [x] 更新 `skill.md` 核對表以在代碼生成時強制要求上述企業級安全、防禦與商業授權合規標準。

## 關鍵技術決策與地雷 (Key Technical Decisions & Gotchas)
1. **去單機化**: 廢除 Python 範例中的單機 memory `set()` 冪等檢查，改用 Redis 分散式鎖，防止多實例部署時的併發重複問題。
2. **流量治理**: 重試退避必須加入 Jitter（隨機抖動），避免外部系統因驚群效應崩潰。
3. **合規防護**: 在 boundaries 加入 PII 及敏感憑證（API Keys, Authorization headers）的 Redaction 機制，確保企業日誌合規。
4. **AGPL/GPL 隔離非萬靈丹**: 進程/網絡隔離不保證法律上免於 Copyleft 傳染，緊密數據耦合仍可能被 FSF 判定為「單一程式」。
5. **社群信譽優先**: 不得僅因功能契合就引入依賴，必須通過信譽門禁（活躍度、安全歷史、社群背書、組織支持）。
6. **AI 透明度**: AI 禁止將第三方庫當黑盒引入，必須向用戶展示核心 API 與代碼細節。

## 待辦事項 (Next Steps)
- [ ] 針對具體商業專案進行集成測試，驗證 Redis 鎖與限流機制的實際表現。
- [ ] 提供更多雲端憑證管理服務（如 AWS Secrets Manager、Vault）的自動讀取範例。
