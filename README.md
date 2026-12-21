# 午夜旅館：偽人入住審查

最新完整專案為 **Godot v6｜307 號房的信**。五晚接待、三項固定檢查、能量管理、升級商店、回頭客與連續故事。

## 直接玩 v6 網頁版

**[開啟 v6 離線對話遊戲](https://jungtzu0603.github.io/midnight-hotel/v6/)**

使用電腦鍵盤與滑鼠：WASD／方向鍵移動、靠近櫃檯按 E、Esc 返回。首次載入需要下載遊戲資源。網頁版固定離線對話，不需要 API 金鑰或本機代理；匯出紀錄會下載 JSON。重新整理會失去本局進度，請先匯出紀錄（紀錄不能匯入續玩）。

網頁版原始碼位於 `godot-v6/`，Web 匯出位於 `v6/`。v6.0.0 Release 保留原桌面交付版本。

## 下載最新版本

**[v6 遊戲、原始碼、報告、簡報與 Demo 下載](https://github.com/jungtzu0603/midnight-hotel/releases/tag/v6.0.0)**

- `MidnightHotel_v6_Mac.zip`：Mac 遊戲包；解壓後執行「開始遊戲.command」。
- `MidnightHotel_v6_Source.zip`：完整原始碼、Python 代理、測試與驗證證據。請與 Mac 包一起繳交。
- `MidnightHotel_v6_Submission.zip`：完整交件資料，包含報告、可編輯簡報、Demo、字幕及附件，保留中文原始檔名。
- `MidnightHotel_v6_Demo.mp4`：約 2 分 59 秒，離線模式、自動操作展示，未示範真實 AI 模型回覆。
- 建議解壓交件資料 ZIP 使用簡報與影片連結。個別下載的附件採英文檔名，若要使用簡報連結，請將影片改名為 `午夜旅館_v6_Demo.mp4`。

## 最新原始碼

開啟 [godot-v6/project.godot](godot-v6/project.godot)，使用 Godot 4.5.1。

- [操作說明](godot-v6/操作說明.txt)
- [版本修改、測試結果與限制](godot-v6/docs/V6_修改與驗證.md)
- [資料與重現](godot-v6/docs/資料與重現.md)
- [測試程式](godot-v6/tests/)／[驗證截圖與紀錄](godot-v6/evidence/)
- [AI 本機代理](godot-v6/server/)：可選功能；離線模式不需要 API 金鑰。

![v6 櫃檯](godot-v6/evidence/23_clear_desk.png)

開發過程使用生成式 AI 協作；尚未驗證真實模型、其他 Mac／視窗尺寸及玩家實際感受。Mac 包不是經 Apple 公證的正式發行版。組員 113029402 的姓名仍待補齊，課程要求的真實 Prompt／生成結果介面截圖也仍需另附。

## 早期網頁版

根目錄的 HTML、CSS、JavaScript 與 GitHub Pages 保留早期網頁作品，**不是 Godot v6**。最新版本請使用上方下載連結。

以下保留早期版本說明：

---

# 午夜旅館 Midnight Hotel

一款以 **溫暖復古 Q 版像素風** 呈現的奇幻櫃檯審查小遊戲。玩家調查邀請函、登記簿、旅館守則和住客線索，選擇允許或拒絕入住；直到夜班結束才揭曉答案和故事。

## 立即試玩

在專案資料夾開啟 `index.html`。不需要安裝套件，亦可透過 GitHub Pages 發布。

遊玩順序：**開始夜班 → 閱讀守則 → 接待三位住客 → 調查文件 → 做出決定 → 夜班結算**。

## 專案架構

```text
midnight-hotel/
├── AGENTS.md            # AI 新增住客、維護遊戲與美術規則
├── README.md             # 說明與 GitHub Pages 教學
├── index.html            # 遊戲畫面
├── css/style.css         # 美術及響應式排版
├── js/app.js             # 遊戲流程
├── data/guests.js        # 第一夜住客、守則、故事資料
└── assets/
    ├── hotel-background.jpg
    ├── wooden-desk.jpg
    └── CREDITS.md         # 素材來源及授權待確認
```

## AI 如何持續新增內容

先讀 `AGENTS.md`。新增住客時，在 `data/guests.js` 的 `guests` 陣列新增完整資料即可，網頁會自動讀取與計算結果。新資料應包含邀請函、登記簿、觀察、兩種反應和結算故事。**新增夜晚**則仍需要先擴充資料模型及夜晚切換功能，規範已有規劃，但第一版尚未實作。

## 發布到 GitHub Pages

1. 登入 GitHub，新建 Public repository，例如 `midnight-hotel`。
2. 將整個專案根目錄的檔案與資料夾上傳到該 repository（`index.html` 必須在根目錄）。
3. 進入 **Settings → Pages → Build and deployment**，選 **Deploy from a branch**、`main`、`/(root)`，儲存。
4. 發布後開啟頁面：`https://<你的GitHub帳號>.github.io/midnight-hotel/`（實際網址依 repo 名稱）。
5. 用公開連結完整玩一輪、確認圖片、文件與結算可操作後再繳交。

## 授權提醒

`assets` 中的兩張 JPEG 是使用者提供的圖片，**目前沒有經查證的授權來源**。在公開 GitHub Pages／公開儲存庫前，請確認原作者授權，或替換成自行製作／有公開使用授權的素材，並更新 `assets/CREDITS.md`。
