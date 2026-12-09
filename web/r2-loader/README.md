# R2 串流引擎載入器

原生 DecompressionStream 可用時串流解壓，否則沿用 fflate 0.8.2（MIT）。在同源 GET 的 index.wasm 請求生效，其餘資源及非 GET 保持原 fetch 行為。引擎內容不變，不宣稱已量測 Safari 記憶體或啟動時間改善。

於儲存庫根目錄執行 python3 tools/test_r2_loader.py，可由本批網頁 ZIP 取出壓縮引擎測試，不需網路或瀏覽器。來源 gzip 因體積未另存一份；ZIP 是這項測試的真實固定資料。完整發布與驗收見 docs/r2-stream-loader/。

## 尚未發布：載入失敗復原批次

目前預設 python3 tools/test_r2_loader.py 會驗證 LoadRecovery ZIP 的 16 項引擎載入與 10 項復原檢查；這批沒有更新 R2。若要重現原串流版，傳入 --web-zip dist/SpiritGuardian-Web-R2-StreamLoad-2026-12-09.zip，僅執行既有 16 項。詳細限制見 docs/r2-load-recovery/README.md。
