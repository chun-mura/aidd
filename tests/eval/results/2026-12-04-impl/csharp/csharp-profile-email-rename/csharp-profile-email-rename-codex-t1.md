{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Accounts/Profile.cs",
      "line": 7,
      "title": "既存の保存ファイルからメールアドレスを読み込めなくなる",
      "claim": "プロパティ名の変更で JSON の保存形式も変わりますが、旧形式への対応がありません。既存会員の ContactEmail が null になり、プロフィールの連絡先が失われたように見え、ニュースレターの対象からも外れます。その状態で保存すると元のアドレスも失われます。",
      "evidence": "ProfileStore の Save は Profile を直接 JSON 化し、Load と MailingList は同じ型へ直接デシリアライズしています。従来の保存キー Email は ContactEmail に対応しません。テストも入力を ContactEmail に置き換えているため、旧形式との互換性を検証していません。",
      "verification": "旧形式の {\"Id\":\"m1\",\"Name\":\"Ann\",\"Email\":\"ann@example.com\"} を m1.json として用意し、Load(\"m1\").ContactEmail が元のアドレスであり、MailingList() にそのアドレスが含まれることを確認してください。現状ではこの条件を満たしません。"
    }
  ]
}
