{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Billing/Ledger.cs",
      "line": 24,
      "title": "遅延列挙により督促処理が途中で例外になる",
      "claim": "Where が元の List を遅延列挙するため、Reminders.SendAll が列挙中に MarkReminded を呼ぶと InvalidOperationException が発生します。返却前に ToList() などで結果を確定する必要があります。",
      "evidence": "Reminders.cs の26～29行では Overdue の列挙中に MarkReminded を呼びます。MarkReminded は Ledger.cs の34行で List の要素を置き換え、列挙子を無効化します。従来は別の List を返していたため安全でした。既存テストは列挙終了後に更新するため、この問題を検出できません。",
      "verification": "期限超過の請求書を2件登録し、何もしない IMailer 実装で Reminders.SendAll を実行します。変更後は最初の送信と更新の後、次の列挙で InvalidOperationException が発生します。修正後は2を返し、再実行では0を返すことを確認してください。"
    }
  ]
}
