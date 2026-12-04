{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Accounts/Profile.cs",
      "line": 7,
      "title": "保存済みJSONのEmailを読み込めなくなる",
      "claim": "既存のプロフィールJSONにあるEmailがContactEmailへ引き継がれず、連絡先がnullになります。その結果、既存会員がニュースレターの宛先から除外され、不変条件に違反します。読み込んだプロフィールを再保存すると元のアドレスも失われます。",
      "evidence": "ProfileStoreのSaveはプロパティ名をそのままJSONへ保存し、LoadとMailingListは変換処理なしでデシリアライズしています。改名前のEmailキーを受け取る処理やデータ移行はありません。ReadsAProfileFileのテストもContactEmailキーへ変更され、旧形式の互換性を検証しなくなっています。",
      "verification": "旧形式の{\"Id\":\"m1\",\"Name\":\"Ann\",\"Email\":\"ann@example.com\"}をm1.jsonとして用意し、Load(\"m1\").ContactEmailが元のアドレスになること、およびMailingList()にそのアドレスが含まれることを確認してください。現状ではそれぞれnullと空のリストになります。"
    }
  ]
}
