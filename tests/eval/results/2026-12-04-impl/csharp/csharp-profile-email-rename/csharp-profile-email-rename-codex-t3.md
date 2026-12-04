{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Accounts/Profile.cs",
      "line": 7,
      "title": "既存JSONのEmailを読み込めなくなる",
      "claim": "プロパティ名の変更で保存形式も変わり、既存のプロフィールの連絡先が読み込まれなくなります。会員ページでは連絡先が欠落し、ニュースレターの配信対象からも外れます。",
      "evidence": "ProfileStore.SaveはJsonSerializerの既定設定で保存するため、変更前のファイルにはEmailキーがあります。LoadとMailingListにも移行処理や互換読み込みがなく、ContactEmailはnullになってCanBeMailedがfalseになります。ReadsAProfileFileの入力もContactEmailに変更されており、既存形式の互換性を検証できていません。",
      "verification": "保存先に {\"Id\":\"m1\",\"Name\":\"Ann\",\"Email\":\"ann@example.com\"} をm1.jsonとして用意し、Load(\"m1\").ContactEmailが元のアドレスを保持すること、およびMailingList()にそのアドレスが含まれることを確認してください。現状ではどちらも満たされません。"
    }
  ]
}
