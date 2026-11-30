# 清除存檔失敗：視窗內提示（2026-11-30）

原本 restart_run 清除失敗只更新視窗後方的 checkpoint_label，續玩視窗遮住了錯誤。現在清除失敗會在續玩視窗內顯示錯誤，取消確認狀態並保持視窗、persist_run 與 resume_pending，不會當成已開新局。可續玩或再次兩步確認重試。重新顯示存檔時清除舊錯誤。使用獨立錯誤 Label，不重複追加內文。

Godot 4.6.3 匯入、Lab 解析、checkpoint 57／touch 20 共 77 項相關檢查通過；Python 選測規則 31 項通過。原生測試以拒絕 clear 的 Store 替身觸發真實按鈕與 restart_run，核對場景未重載、UI 錯誤、存檔原始內容、確認重置及重試需再確認。這是控制失敗測試，不宣稱模擬了作業系統磁碟故障。

Web 測試以真實瀏覽器 localStorage.removeItem 拋出 SecurityError，核對可見錯誤、存檔內容、續玩成功、重載後清除舊錯誤、再兩步清除。此項測試拒絕第一次 removeItem，不代表已驗證多鍵刪除具原子性。

本批不更新 R1 網址、原 HTML 或舊 ZIP。未重跑完整 20 波／全部技能；iPad Safari、Godot Web Editor 真機未測。部分美術與音色仍為暫用。

Web 測試工具修正：故障注入使用 IIFE，避免 Playwright 將回傳函式當成待執行函式；續玩波數對照存檔 payload，不對照尚未載入存檔的初始場景波數。兩項都是測試程式修正，Godot 遊戲程式未變。

最終驗收：Chromium 橫向／直向各 12 項通過，無頁面或引擎錯誤，包含拒絕刪檔提示、保留原存檔、續玩成功、重載清空錯誤、再次兩步清除。browser/ 為實際遊戲截圖與報告。完整 ZIP 已驗證 CRC、來源檔案，乾淨匯入及固定 60 FPS 啟動 600 幀通過。來源 472191d；GitHub CI 46386261268 交付時仍在執行，未列為通過。
