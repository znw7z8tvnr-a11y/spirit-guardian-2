# R2 串流引擎載入器

原生 DecompressionStream 可用時串流解壓，否則沿用 fflate 0.8.2（MIT）。在同源 GET 的 index.wasm 請求生效，其餘資源及非 GET 保持原 fetch 行為。引擎內容不變，不宣稱已量測 Safari 記憶體或啟動時間改善。

於儲存庫根目錄執行 python3 tools/test_r2_loader.py，可由本批網頁 ZIP 取出壓縮引擎測試，不需網路或瀏覽器。來源 gzip 因體積未另存一份；ZIP 是這項測試的真實固定資料。完整發布與驗收見 docs/r2-stream-loader/。

## 尚未發布的獨立批次

目前預設 python3 tools/test_r2_loader.py 驗證 RecoveryFocus ZIP：16 項載入＋19 項復原／焦點。這批與前批 LoadRecovery 都沒有更新 R2。舊批次請切換其 tag 後執行；原串流版仍可傳 --web-zip dist/SpiritGuardian-Web-R2-StreamLoad-2026-12-09.zip，僅執行既有 16 項。詳見 docs/r2-recovery-focus/README.md。

## 專用 CI

目前 ZIP、雜湊、Godot 基準 tree 與預期測試數目由 batch.json 指定，之後獨立批次要同時更新此資料。r2-loader.yml 在相關 web／ci／godot 分支執行相同的封裝驗收；若遊戲 tree 改變，需先做遊戲驗收後才可更新基準。此工作不發布 Site，測試工作目錄與報告置於忽略的 qa/。詳見 docs/r2-loader-ci/README.md。

目前 CI 亦會核對完整 ZIP CRC、包內檔案清單與大小／雜湊，並由 batch.json 的 runtime_sha256 鎖定引擎 JS、壓縮 WASM 及遊戲 PCK。更新它們需先驗收新版，不能只重算 ZIP 雜湊。詳見 docs/r2-package-integrity/README.md。
