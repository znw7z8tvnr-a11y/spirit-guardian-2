# 獨立批次：R2 載入失敗提示與手動重新載入（2026-12-09）

這批只保存至獨立 GitHub 分支與網頁 ZIP，不更新 R2 Site；等使用者要求「整合成試玩」才發布。

Godot 原有下載器已會自動嘗試 4 次，故未新增 fetch 重試層。最後失敗時，原始英文／原始錯誤提示改為中文提示，加入手動「重新載入」按鈕（48px 最小高度）與 role=alert。重新載入前先鎖定動作，避免連點或後續失敗回呼重複觸發；若瀏覽器拒絕導航，顯示使用瀏覽器重新整理的說明並允許再次手動嘗試。模組本身缺失時仍有純文字中文後備提示。

不讀取或寫入 localStorage，不主動清除進度、不改遊戲規則。引擎 JS／壓縮 WASM／PCK／串流載入器逐檔與前批相同，只有 HTML、README、檔案清單更新，並新增 load-recovery.js，詳見 bundle-diff.json。Godot 專案 ZIP 沿用 R2，沒有為純網頁提示修改製作假更新的專案 ZIP。

同一份最終網頁 ZIP：16 項既有引擎載入檢查＋10 項復原檢查通過。復原檢查以 Node DOM test double 執行真實模組、真實匯出 HTML 的 displayFailureNotice，以及真實 Godot Preloader 程式，確認 4 次嘗試與三次 1000ms 排程後才進入提示；測試以微任務替代實際等待，不把排程檢查說成真實 3 秒等待。涵蓋中文／ARIA／樣式設定、零自動重載、連點、重複回呼、禁止導航後再試、不直接操作儲存、不額外呼叫 fetch，以及缺少模組的後備提示。

DOM test double 不等於瀏覽器渲染或真實觸控，未提供截圖，也未測 iPad Safari。原生 Godot 未改動，沿用 R2 驗收，不重跑完整 20 波或全部技能。ZIP CRC／來源比對與 Node 語法檢查通過；尚未宣稱線上新功能或實機驗收完成。

重現：python3 tools/test_r2_loader.py。Web 原始匯出 index.js、index.wasm.gz、PCK 及 fflate 均放在 ZIP 作為真實固定資料，不需額外下載依賴。程式與 HTML 模板位於 web/r2-loader/。
