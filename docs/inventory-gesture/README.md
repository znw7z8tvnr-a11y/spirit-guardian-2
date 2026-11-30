# R1 後續獨立優化：背包全方向滑動防誤選（2026-11-30）

inventory_view.gd 原本只偵測垂直超過 12 邏輯像素；現在使用與獎勵卡一致的 12 像素總位移門檻。橫向／斜向成立拖曳也取消卡片按壓；純橫向不捲動畫面。拖曳期間 select_item 與 confirm_candidate 直接拒絕操作，避免改變預選或送出裝備訊號。

補上 InputEventScreenTouch.canceled 清理；放手／取消／失焦依既有閱讀位置規則清除手勢，取消保留目前候選。不用「仍追蹤手指」阻擋正常點擊，保留前批已驗證的 emulated mouse／ScreenTouch 事件順序。物品可用性、背包分類、連線與存檔不變。

Godot 4.6.3 匯入及 Lab 解析通過，inventory 49／inventoryfilters 35／tree 84／touch 20，共 188 項相關引擎檢查通過，Python 選測規則 31 項通過。新增以可裝備候選測試左右橫滑與斜滑，同時呼叫預選／確認，核對候選、裝備與實際 apply_requested 訊號均不變；另驗證觸控取消。既有短背包、固定操作列、小數捲動、失焦恢復及翻頁檢查保留。

Web 增加兩方向畫面各三種卡片內觸控手勢，核對候選、確認可用性、裝備、連線與物品數量保持；再接原有短橫向實際捲動、失焦恢復、分類、換頁及替換流程。結果與交付資訊另記。

沿用獨立優化分支 godot/reward-scroll-2026-11-30，另存本批標記；不更新 R1 網站、原 HTML 或舊 ZIP。不重跑完整 20 波或全部技能；美術與音色仍有暫用內容，iPad Safari 尚未真機驗收。

本機 Web 橫直向各三種手勢、十二項背包回歸通過，無頁面／引擎錯誤（browser/）。包含真實卡片內觸控、短橫向捲動、失焦後重新拖曳、固定操作列、分頁及候選取消、裝配與返回施法。截圖為實際遊戲。完整專案 ZIP 預設 Lab，通過 CRC、來源逐檔比對、乾淨匯入與 600 幀啟動；檔名與雜湊見 project-zip.json。

來源 2102e1a9be27fdf5a4bcff4ac63a783f1de67395；[本批 CI 46381774456](https://github.com/znw7z8tvnr-a11y/spirit-guardian-2/actions/runs/46381774456) 交付時仍在執行；2026-11-30 續批查證已 completed/success。上一批 46380573220 已查證 completed/success，舊標記與 ZIP 未改動。
