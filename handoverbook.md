# Handover Book - Glue Coding Skill

**最後更新時間**: 2026-06-18

## 專案概述 (Project Overview)
Glue Coding Skill 是一個引導 AI 代理（Agent）作為「系統集成者」而非「代碼創造者」的 Skill，強調以最少量的膠水代碼串聯成熟的開源組件與系統。

## 當前狀態 (Current Status)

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
- [ ] 更新 `install.sh` 與 `install.ps1` 以包含新的 `references/dependency-evaluation.md` 檔案。
- [ ] 針對具體商業專案進行集成測試，驗證 Redis 鎖與限流機制的實際表現。
- [ ] 提供更多雲端憑證管理服務（如 AWS Secrets Manager、Vault）的自動讀取範例。
