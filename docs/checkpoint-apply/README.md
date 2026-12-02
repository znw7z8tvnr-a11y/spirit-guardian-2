# 續玩套用被拒絕：視窗內提示（2026-12-02）

resume_checkpoint 讀到有效存檔，但 Store.apply 因場景前置條件拒絕套用時，原本只更新被視窗擋住的 checkpoint_label。現在也在續玩視窗內提示「目前無法套用續玩進度」，保留視窗、存檔與重試，取消準備中的清除確認。restoring_checkpoint 仍在套用結束後重設，不在失敗分支寫存檔或關閉視窗。

原生測試設置實際 apply 前置拒絕條件 game.over=true，以真實續玩按鈕觸發，驗證畫面仍停在第 0 波、resume_pending 與 persist_run 保留、restoring_checkpoint 已解除、錯誤文字可見、重試按鈕啟用，以及存檔原始位元組未變；之後移除條件，繼續既有恢復與讀取測試。不以 Store 替身偽造 apply 結果。

Web 僅跑現有橫直向續玩／備份／拒絕讀取／拒絕刪除／進度更新與消失的操作回歸，沒有注入遊戲狀態去製造 apply 拒絕。因此新失敗分支由原生實際拒絕測試驗證，未宣稱瀏覽器實際觸發該分支。

不更新 R1 網址、原 HTML 或舊 ZIP。未重跑完整 20 波或全部技能；iPad Safari／Godot Web Editor 真機未測。部分美術與音色仍為暫用。
