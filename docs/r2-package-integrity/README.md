# 獨立批次：網頁包逐檔與遊戲資料核對（2026-12-28）

前批只核對 ZIP 外層 SHA256 與 Git 的 Godot tree；現在再驗整包 CRC、拒絕重複檔名、核對 FILES.json 中每個資產的實際大小與 SHA256，拒絕未列入清單的資產。另在 batch.json 鎖定 index.js、index.wasm.gz、index.pck 的既有雜湊；即使更換 ZIP 並重算外層／內層清單，遊戲或引擎仍須符合已驗收基準。

不修改現有網頁包或遊戲檔案，不更新 R2 Site；沒有因為只改驗收工具而產生內容相同的新 ZIP。真正更新 Godot／引擎時，需先驗收新版，再明確更新 tree 與執行檔基準。

21 項封裝／流程檢查通過（前批 13＋新增 8）：產生真實 ZIP 固定資料，驗證遊戲資料替換、內層雜湊／大小錯誤、重複檔名、未列資產、CRC 損壞、缺少核心檔宣告與缺少基準。測試刻意重算外層雜湊，確認不是只被舊的整包檢查攔下；同時保留稀疏補檔、Git 基準與測試結果數量檢查。

實際既有 RecoveryFocus ZIP 通過新增核對，再完成 16 項載入＋19 項復原／焦點檢查。DOM test double 與 Node WebAssembly 測試不等於瀏覽器或 iPad Safari 驗收，本批未做新實機測試，也未重跑 20 波。遠端 CI 結果另記，不把本機結果當遠端成功。

重現：python3 tools/test_r2_loader_artifact.py；python3 tools/r2_loader_artifact.py；python3 tools/test_r2_loader.py --report qa/r2-package-loader.json。

遠端驗收：GitHub Actions 52203726132（來源 af3af1d）已 completed／success；21 項封裝／流程檢查、指定 ZIP 補檔與基準核對、35 項封裝載入器檢查及報告上傳全部成功。連結見 ci.json。
