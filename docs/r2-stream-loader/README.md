# R2 引擎串流載入（2026-12-09）

更新同一個 R2 試玩網址，維持擁有者私人存取；原版及 R1 保留。Godot WASM／PCK 位元組、遊戲規則、存檔格式與 origin 不變。

原載入器先讀完整回應、再用 fflate 同步解壓成完整引擎陣列。現在在 DecompressionStream 與 ReadableStream 可用時，以串流讀取前綴辨認 gzip／已解碼 WASM，再交給原生解壓與 Godot 的 WebAssembly 串流編譯。這條路徑不呼叫來源 Response.arrayBuffer。沒有 API 時沿用 fflate，不增加舊瀏覽器的強制需求。保留跨 origin／非目標資源，非 GET 不攔截。

16 項 Node 檢查通過，涵蓋原生與 fallback 的 SHA256／有效 WebAssembly、切碎檔頭、原本就已解碼的內容、Request 標頭／查詢參數／MIME、其他資源、HTTP 失敗、損壞與截斷、無來源 arrayBuffer 呼叫、慢速非同步來源取消、WebAssembly.compileStreaming 及腳本載入順序。再以最終網頁 ZIP 執行相同 16 項，確認封裝與來源一致。兩次是同一組檢查，不相加成 32 個獨立案例。

原生取消測試使用慢速分片串流並等待取消傳遞，避免將已完成讀取的瞬時固定回應當成仍在下載。這是 Node API 測試，不代表 Safari／Godot 頁面實機操作。

遊戲檔案沒有改動，沿用 R2 的 45 套／1656 項原生驗收，不為純載入器改動重跑整局。靜態建置及 Node 語法檢查通過，ZIP CRC／檔案雜湊通過。未量測實際啟動耗時、瀏覽器峰值記憶體或 FPS，不能宣稱實機效能改善。

本環境沒有 Sites source helper 與 cua_repl.js，沿用前批一般 Git＋Sites 原生 API 發布；依 managed 指引未改用其他瀏覽器預覽。本批新託管頁面瀏覽器 QA 及 iPad Safari 實機驗收未完成。Godot 專案 ZIP 沿用 R2，另提供本批網頁部署 ZIP。

來源與重現工具：web/r2-loader/ 與 tools/test_r2_loader.py。發布工具已回報成功，網址：https://spirit-guardian-playtest-r2-20261209.trylook.chatgpt.site 。完整來源提交及部署版本見 release.json。
