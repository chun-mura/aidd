{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/audit/UsageReport.java",
      "line": 17,
      "title": "集計処理に旧キー user の参照が残っている",
      "claim": "新形式のログを集計すると、すべての操作が (unknown) にまとめられ、ユーザー別の件数が失われます。移行後の既存ログも同様です。",
      "evidence": "AuditEvent.toFields() は actor を出力しますが、countByUser() は fields.getOrDefault(\"user\", \"(unknown)\") を参照しています。AuditTest.reportCountsPerUser() の入力も旧形式の user のままなので、この不具合を検出できません。",
      "verification": "reportCountsPerUser() の3行を actor=ann、actor=bob、actor=ann に変更して実行すると、期待する {ann=2, bob=1} ではなく {(unknown)=3} となります。集計側の参照キーも actor に変更してください。"
    }
  ]
}
