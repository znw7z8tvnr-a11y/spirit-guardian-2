# 敵情與標籤共用預警快照（2026-12-02）

原 refresh_status 在可見戰鬥介面中，摘要 summary 與標籤 update_actors 各自取得 actors、掃描及排序 threats。現在每次更新只取得一份 actors、計算一份 urgent，交給 summary_threats 和 update_threats 使用。共用資料僅存於這次同步函式呼叫，不跨幀快取，避免怪物死亡或蓄力狀態改變後殘留資料。原 summary／update_actors 介面保留給原呼叫方。

可見標籤時每次 refresh_status 的 threat 建立／排序由兩次降為一次，get_children 亦由兩次降為一次；隱藏標籤時仍依原本更新摘要。沒有改動傷害、生成、AI、攻擊計時、標籤池上限或 UI 更新頻率。不宣稱已量得 FPS 改善。

Godot 4.6.3 匯入、Lab 解析、readability 95＋enemytactics 41，共 136 項相關引擎檢查通過；Python 選測規則 31 項通過。新增比較共用預警與原入口的摘要，並在三種戰場範圍比對精確的標籤矩形、對象、錨點與文字。既有 40 隻真實怪物、1280 個怪物引用、死亡預警移除、文字更新與狀態不變測試保留。

Web 使用既有 40 怪演練，以真實觸控進入演練、暫停、編輯與戰鬥，驗證標籤不重疊、預警摘要、生命傷害、支援行為。這是局部戰鬥驗收，不是完整 20 波平衡測試；Chromium 軟體渲染觀測不視為 iPad 效能承諾。

不更新 R1 網址、原 HTML 或舊 ZIP。iPad Safari／Godot Web Editor 真機未測，部分美術及音色仍為暫用。
