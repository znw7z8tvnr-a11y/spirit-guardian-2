# 獨立批次：接近倒數的敵情排序（2026-12-28）

原排序用 is_equal_approx 將接近的倒數當成相等，再比較怪物 ID，可能讓較晚的預警排到較早預警前面；近似相等也不能作為一致的排序等價關係。現在嚴格比較剩餘時間，完全同時才比較 ID；同一隻怪物完全同時的兩種預警，固定先靈彈、再戰術。顯示到小數一位的格式仍保留，沒有改動攻擊時間、傷害或 AI。

在三隻真實薩滿使用 0.500008、0.500004、0.5 秒的警告時間，六種輸入排列於修改前全數未按最早出手排序；保留 before-regression.json。修改後同樣六例通過，另兩例完全相同時間的 ID 順序、一例同怪物同時靈彈／戰術順序也通過。測試後還原原警告值，原有生命／計時不變檢查保留。

Godot 4.6.3 乾淨匯入及 Lab 解析通過。readability 118、enemytactics 41、integration 18、modules 39、localization 21、touch 20，共 257 項相關引擎檢查通過；Python 選測規則 31 項通過。沒有只做語法檢查。

獨立分支與 Godot 專案 ZIP 保存，R2 Site 不更新。Godot tree 與 Web CI 的舊 R2 基準不同是預期現象；之後要求整合試玩時，應重新匯出並驗收，再更新其 ZIP／game tree／runtime 基準，不能只繞過基準核對。

本批未重跑完整 20 波平衡，未提供概念圖或遊戲截圖。瀏覽器與 iPad Safari 實測未在本機執行；遠端工作結果另記。部分美術／音效仍為暫用。

交付 ZIP：SpiritGuardian-Godot-EnemyWarningOrder-2026-12-28.zip（3,848,429 bytes），來源 4f10c59fc5eecf47ee692ec20cf4dd551bae9753。ZIP CRC、逐檔來源比對通過；解壓至全新目錄，以 Godot 4.6.3 重新匯入及啟動 600 frames 通過，沒有腳本錯誤。這是無視窗啟動驗證，不代表瀏覽器或實機驗收。GitHub Actions #104 已排隊，提交本報告時尚未完成。
