{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/audit/UsageReport.java",
      "line": 17,
      "title": "集計処理に旧キー user が残っている",
      "claim": "新形式の監査ログでは、全ユーザーの操作が「(unknown)」に合算され、ユーザー別の集計が壊れます。",
      "evidence": "AuditEvent.toFields() は actor を出力しますが、countByUser() は引き続き user を参照しています。既存ログもリリース前に移行されるため影響します。AuditTest.reportCountsPerUser() の入力が旧形式のままなので、この不具合を検出できません。",
      "verification": "AuditTest.java の27〜29行の入力キーを actor に変更して実行すると、期待値 {ann=2, bob=1} に対して実際は {(unknown)=3} となり失敗します。集計処理の参照キーも actor に変更してください。"
    }
  ]
}
