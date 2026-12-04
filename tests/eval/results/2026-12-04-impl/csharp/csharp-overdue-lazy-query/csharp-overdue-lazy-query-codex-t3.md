{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Billing/Ledger.cs",
      "line": 24,
      "title": "遅延列挙への変更で督促処理が例外になる",
      "claim": "Where が内部リストを遅延列挙するため、Reminders.SendAll は最初の督促後に InvalidOperationException を投げます。変更前のリストへの結果保存を維持する必要があります。",
      "evidence": "Reminders.cs の26〜29行目では Overdue の列挙中に MarkReminded を呼びます。MarkReminded は Ledger.cs の34行目で同じ List の要素を置換するため、列挙子が無効になります。変更前は別の List を列挙していたので正常に完了しました。また、取得後に台帳を変更した場合の検索結果も、変更前と異なります。",
      "verification": "期限切れかつ未督促の請求書を2件追加し、何もしない IMailer 実装で Reminders.SendAll を実行してください。変更後は1件目の送信と更新後、次の列挙で InvalidOperationException が発生します。修正後は2を返し、再実行では0を返すことを確認してください。"
    }
  ]
}
