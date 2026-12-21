# v6 離線網頁部署

網址：https://jungtzu0603.github.io/midnight-hotel/v6/

Godot 4.5.1、Compatibility / WebGL 2、單執行緒 Web 匯出。GitHub Pages 從 main 根目錄發布，v6/ 為新遊戲，原網頁內容保留。

網頁固定離線對話；設定不提供 AI 開關，ask() 的 Web 分支不能發出模型請求。不需要任何後端。JSON 匯出使用 JavaScriptBridge.download_buffer，桌面仍使用原檔案匯出流程。

## 重建

安裝 Godot 4.5.1 與同版本 Web 匯出樣板，在儲存庫根目錄執行：

```sh
godot --headless --path godot-v6 --editor --import
godot --headless --path godot-v6 --export-release Web ../v6/index.html
```

將 v6/ 的全部輸出一起提交，不要改名或只傳 HTML。此目錄的 index.pck 已加入 gitignore 例外。保留相對資源路徑；單執行緒不需要 COOP/COEP 回應標頭。

## 使用限制

需要支援 WebAssembly / WebGL 2 的桌面瀏覽器與鍵盤；未提供手機觸控移動。首次需要網路下載資源，離線模式意指預設對話而非保證斷網重載可用。瀏覽器可能等使用者點擊後才啟動音訊。重新整理不保留遊戲進度，匯出 JSON 是紀錄，不是續玩存檔。

原 v6.0.0 Release 的 Mac 包和原始碼 ZIP 保持原交付版本；本次 Web 適配以 main 的 godot-v6/ 為準。

## 已驗證

- Godot 75 項 v6 修正測試、256 項流程測試通過。
- 本機 HTTP + 桌面 Chrome：真實鍵盤 E 與滑鼠事件完成離線對話、鏡面檢查、五位客人允許與確認、天亮結算、商店購買加班費及進入第二晚。
- 瀏覽器實際下載 night_record_v6.json，解析確認一晚五筆決定；未觀察到 /chat 或本機代理請求，沒有 JavaScript 或引擎錯誤。
- 截圖與測試紀錄見 evidence/web/。這是功能驗證，不是最佳玩法示範，也不是玩家研究。
- 尚未在瀏覽器手動玩完全部五晚；Safari、Firefox、手機、音效聽感尚未驗證。

重跑瀏覽器測試需要 Playwright 與 Chromium；啟動儲存庫根目錄靜態 HTTP 服務後執行 `GAME_URL=http://127.0.0.1:8768/v6/ node godot-v6/tests/web_smoke.cjs`。可用 CHROME_PATH 指定 Chrome。腳本使用實際滑鼠，不修改遊戲狀態；商店抽取隨種子不同，購買結果須配合輸出截圖判讀。
