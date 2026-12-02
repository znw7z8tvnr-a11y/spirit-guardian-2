# 旋轉畫面取消清除確認（2026-12-02）

原本成熟的清除確認在視窗尺寸改變後仍保留，即使操作位置已變。現在 CheckpointView.resized 取消確認，停用確認期限處理，並以 NOTIFICATION_SCROLL_BEGIN 取消三個按鈕尚未完成的按壓。與失焦／應用暫停共用 cancel_interrupted_input，不增加計時器，也不寫存檔。

Godot 4.6.3 匯入與 Lab 解析通過，checkpoint 82＋touch 20，共 102 項相關引擎檢查通過；Python 選測規則 31 項通過。新增以真實 Control.size 變更觸發 resized，確認已成熟清除狀態取消、首次再點只重新確認、存檔原始位元組不變。

Web 在有效存檔提示中先進入清除確認，再實際互換 viewport 寬高，於新位置點清除，驗證進度與存檔保留；轉回原方向後再點仍只重新確認。之後繼續既有失焦取消與明確清除、續玩等回歸。這是 Chromium viewport 方向變更測試，並非 iPad 實體旋轉／Safari 事件實測。

不更新 R1 網址、原 HTML 或舊 ZIP。不重跑全部技能及完整 20 波；iPad Safari／Godot Web Editor 真機未測，部分美術與音色仍為暫用。

最終驗收：Chromium 橫向／直向各 17 項通過，無頁面或引擎錯誤。已成熟的確認在交換 viewport 寬高後失效，新位置首次點擊仍保留原存檔；轉回原方向亦需重新確認。browser/ 是實際遊戲截圖與紀錄。完整 ZIP CRC、來源比對、乾淨匯入及固定 60 FPS 啟動 600 幀通過。來源 a64c7b7；本批 CI 46824079747 交付時仍在執行，未列為通過。
