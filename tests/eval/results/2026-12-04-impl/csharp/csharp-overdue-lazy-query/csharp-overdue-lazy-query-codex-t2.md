{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Billing/Ledger.cs",
      "line": 24,
      "title": "遅延評価によって督促処理中に例外が発生する",
      "claim": "Where が元のリストを直接列挙するため、Reminders.SendAll は最初の請求書を督促した後に InvalidOperationException で中断します。従来のスナップショットを返す挙動も失われています。",
      "evidence": "Reminders.cs の26〜29行は Overdue を列挙しながら MarkReminded を呼びます。MarkReminded は Ledger.cs の34行で List の要素を置換し、列挙子を無効化します。従来は別の List を列挙していたため、この更新は安全でした。既存テストは列挙中の更新を検証していません。",
      "verification": "期限超過の請求書を2件登録し、記録用 IMailer を渡して Reminders.SendAll を呼びます。従来は2件送信して2を返しますが、変更後は1件目の送信と更新後、次の列挙で例外になります。Where の結果を ToList() などで呼び出し時に確定させれば、従来の挙動を維持できます。"
    }
  ]
}
