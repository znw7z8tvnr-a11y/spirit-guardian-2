# 獨立批次：載入器專用 GitHub 驗收（2026-12-28）

原 Godot workflow 的 push 分支只包含 godot/**，近幾批 web/** 沒有自動驗收。新增 r2-loader.yml，接收 web/**、ci/**、godot/** 中與載入器相關的變更，以及對應 PR／手動執行。原 Godot workflow 保留；本批沒有更新 R2 或遊戲檔案。

新工作只使用 Python 3.12 與 Node 24，執行載入器／復原驗收，避免為純網頁批次安裝 Godot、匯出整局。以 batch.json 指定目前 ZIP、SHA256、已驗收的 Godot tree 與預期測試數量；未來更換批次只需更新此資料。CI 先稀疏取出工具及程式，再取出單一指定 ZIP，不簽出全部歷史網頁包。

核對遊戲 tree 與未提交的 Godot 修改，若與 R2 基準不同便要求重新做遊戲驗收，而不假裝這個工作可取代完整 Godot 驗收。預設測試必須完整回報 loader 16＋recovery 19；遺漏群組、數量改變或任何失敗都不能通過。只驗證雜湊，不嘗試自動覆寫損壞包。

本機：13 項流程檢查通過，包含真實 Git 的稀疏補檔、遊戲提交／未提交修改攔截、損壞與缺失 ZIP、非法路徑、遺漏／數量錯誤／失敗案例。先前測試抓出 git sparse-checkout add 不接受 --no-cone，已修正為沿用現有非 cone 設定；cone 模式會明確拒絕，避免誤取整個 dist。實際專案再成功補出指定的約 20MB ZIP 並執行 35 項檢查。YAML 以解析器檢查結構，遠端工作結果另記，不能將本機結果當成 GitHub 已成功。

Node DOM test double 仍不等於瀏覽器／VoiceOver／iPad Safari。這批只補自動驗收入口，沒有新瀏覽器實測、未量測遊戲效能，也未重跑 20 波。原始遊戲及網頁 ZIP 均沿用前批，沒有製作內容相同的新 ZIP。

重現：python3 tools/test_r2_loader_artifact.py；python3 tools/r2_loader_artifact.py --materialize（非 cone 稀疏 checkout，正常完整 checkout 已有 ZIP 則不需補檔）；python3 tools/test_r2_loader.py --report qa/r2-loader.json。

遠端驗收：來源 aef47c5 的 GitHub Actions 52203076831 已 completed／success。僅一個 loader 工作，完整步驟（13 項流程檢查、補出指定 ZIP、遊戲基準核對、35 項封裝檢查及上傳報告）全部成功；沒有安裝 Godot 或新做遊戲匯出。CI 連結見 ci.json。
