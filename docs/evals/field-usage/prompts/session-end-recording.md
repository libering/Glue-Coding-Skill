# 工作階段結束紀錄

只在已啟用紀錄、獲准寫入，且本次工作符合 `heat-swap-rule.md` 任一條件時執行。
使用者明確表示結束或要求交接時，為這個工作階段追加一筆。一般回覆、暫停等確認、重複收尾都不追加。
若直接關閉視窗，模型無法補寫。

## 寫入方式

1. 使用本次工作階段固定的本機匿名代號。首次記錄時隨機產生，後續沿用；不要保存原始識別碼或對照表。
2. 以本機時間決定月份，寫到 `glue-coding-skill` 專案的 `docs/evals/field-usage/raw/field-usage-YYYY-MM.jsonl`。不要寫進目前開發專案。
3. 若已記錄同一代號就跳過。用 JSON 序列化工具產生單行 UTF-8，每筆結尾換行，不加尾逗號。只追加，保留舊資料。
4. 找不到目標專案、沒有寫入權限或寫入失敗時，說明未記錄。不要在回覆中列印紀錄。

## 欄位

| 欄位 | 型別 | 限制 |
|---|---|---|
| `session_id` | string | 只用本機匿名代號 |
| `timestamp` | string | ISO 8601，含時區 |
| `skill_loaded` | boolean | 曾成功載入或成功讀取技能正文為 true；事後停用仍為 true |
| `reason` | string | 選用「外部整合」「依賴選型」「介接層」「韌性」「MCP」「拒載」「載入後停用」「載入失敗」「未載入」 |
| `references_read` | string[] | 只列實際讀過的 `glue-coding/references/` 相對檔名，未讀用 `[]` |
| `user_rating` | string | 只採用使用者明示的 `helpful`、`neutral`、`intrusive`，未評用 `none` |
| `notes` | string | 預設空字串。只保留使用者同意的非敏感分類，不摘錄對話 |

禁止記錄對話、個人資料、主機路徑或任何敏感內容。`raw/` 只留在本機。

## 單行範例（虛構）

```json
{"session_id":"範例","timestamp":"2026-12-31T12:00:00Z","skill_loaded":false,"reason":"拒載","references_read":[],"user_rating":"none","notes":""}
```
