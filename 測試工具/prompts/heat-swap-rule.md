## Glue Coding 熱插拔

只適用於 coding 分類專案。每次工作階段首次遇到以下任務時，先檢查使用者有沒有拒載：

- 串接外部 API、SDK、佇列、資料庫或 Webhook。
- 選用或評估第三方依賴。
- 撰寫連接外部系統的 adapter、gateway 或 facade。
- 處理外部呼叫的 timeout、retry、circuit breaker 或冪等性。
- 建立 MCP 伺服器。

使用者說「這次不用」、「不用技能」或「不用 glue-coding」時，本次工作階段不載入、不再提醒。若已載入，就停止套用，保留已發生的載入紀錄。

符合任一條件且沒有拒載時，透過技能工具載入 `glue-coding` 一次，依技能指引處理。工具失敗時如實說明。未涉及上述任務時略過。

已啟用使用紀錄的專案，在使用者明確收尾時依 `session-end-recording.md` 處理一次，包括拒載情況。
