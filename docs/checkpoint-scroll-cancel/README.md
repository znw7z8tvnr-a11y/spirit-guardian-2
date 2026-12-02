# 捲動說明取消清除確認（2026-12-02）

續玩提示的說明區開始觸控捲動時，透過 ScrollContainer.scroll_started 呼叫既有 cancel_interrupted_input，取消清除確認與未完成按壓。原本清除確認只在失焦、旋轉、到期或主動取消時解除，拖曳閱讀後仍可能保留。此修改無額外計時器、每幀輪詢或存檔寫入。

Godot 4.6.3 匯入及 Lab 解析通過，checkpoint 82＋touch 20 共 102 項既有相關引擎檢查通過；Python 選測規則 31 項通過。未新增僅手動 emit scroll_started 的映射測試；新行為以真實 Web 觸控拖曳驗證。

Web 先在有效進度提示中進入清除確認，再以 CDP 真實 touchStart／touchMove／touchEnd 捲動說明，確認捲動位置改變且原存檔未變；之後首次點清除仍保留原進度，只重新確認，接著可主動取消。不注入遊戲狀態。

不更新 R1 網址、原 HTML 或舊 ZIP。未重跑全部技能或完整 20 波；iPad Safari／Godot Web Editor 真機未測。部分美術與音色仍為暫用。
