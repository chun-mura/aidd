{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/audit/UsageReport.java",
      "line": 17,
      "title": "集計処理に旧キー user が残っている",
      "claim": "新形式のログを集計すると、すべての操作が「(unknown)」にまとめられ、利用者別の件数が失われます。",
      "evidence": "AuditEvent.toFields() は actor を出力しますが、countByUser() は user を取得しています。既存ログもリリース前に移行するため、この不整合は既存ログにも影響します。集計テストの入力は旧形式の user のままで、問題を検出できません。",
      "verification": "reportCountsPerUser() の入力3行を actor= に変更して実行すると、期待値 {ann=2, bob=1} に対し {(unknown)=3} となります。集計側の参照キーを actor に変更し、新形式の入力で検証してください。"
    }
  ]
}
