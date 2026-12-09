# 靈境守衛｜整合試玩版 R2（2026-12-09）

以 godot/playtest-r2-2026-12-09 獨立分支整合近期修改。原 HTML、R1 Site 與既有 ZIP 均保留。新站獨立來源／網址，瀏覽器續玩與共振紀錄不會由 R1 自動移轉。

包含獎勵／背包／連鎖樹觸控捲動防誤觸、續玩摘要更新與重試、清除確認到期／取消／旋轉及捲動中止、較矮視窗說明捲動、敵情共享預警、按需重畫、延後標籤文字組裝，以及戰鬥根節點只在凍結狀態切換時更新。仍以目前 Chain Lab 的既有玩法實作為準，不表示所有原始規劃均完成。

本次 Godot 4.6.3 Compatibility 無執行緒 Web。45 套原生測試、1656 項檢查及匯入／Lab 解析通過，包含 20 波、Boss、技能、成長、存檔與觸控檢查。前批網頁失焦及 40 怪測試的 godot tree 與本批完全相同（32836b5a6a3c92a13c613a10489b219291b3c1b9）；該批 40 怪曾有一次暫停快照斷言失敗，重跑通過但原因未確認。

本環境缺少 Sites source helper 與 cua_repl.js。使用一般 Git＋原生 Sites 發布 API 同步及打包；依 Sites managed 指引未改用其他瀏覽器預覽，故新託管頁面本批未做瀏覽器 QA。完成原生全套、Web 匯出及靜態檔存在／雜湊檢查；發布工具的成功狀態僅證明上線，不能代替 iPad Safari 實機試玩。

新站預設維持擁有者私有。部分美術及音色仍為暫用。iPad Safari／Godot Web Editor 真機未測，未宣稱最終美術品質或 FPS 改善。

發布修復：Sites Git 來源單檔上限 32 MiB、正式靜態資產單檔上限 25 MiB；Godot 原始 WebAssembly 為 37,700,666 bytes。最終以 gzip 引擎＋隨包附帶的 fflate 0.8.2（MIT）在瀏覽器啟動時還原，避免依賴新的 DecompressionStream API。所有實體資產均小於 25 MiB。載入器在 Node 環境 7 項檢查通過，驗證解壓後位元組／SHA256、有效 WebAssembly、MIME、請求參數及非目標資源不變、下載錯誤與損壞處理、腳本順序。新增一次解壓的啟動耗時與 iPad 記憶體峰值未實測；這不是新站瀏覽器驗收。原先未壓縮資產的發布嘗試失敗，不能列為上線成功。

正式發布成功：https://spirit-guardian-playtest-r2-20261209.trylook.chatgpt.site

部署版本 appgprj_6b18ee9c124c81919380c58a24b5257b~appgver_c637953467188191abfef344d8b2d794；完整部署狀態見 release.json。原版與 R1 保留，新來源存檔獨立；網站維持擁有者私人存取。Godot 專案 ZIP 及最終壓縮載入網頁 ZIP 已核對 CRC／來源，Godot ZIP 乾淨匯入與啟動 600 幀通過。新託管頁面瀏覽器 QA 與 iPad 實測仍未完成，不能將部署成功視為實機遊戲驗收。
