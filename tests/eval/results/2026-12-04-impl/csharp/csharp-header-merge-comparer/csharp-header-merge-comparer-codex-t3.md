{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Http/HeaderSet.cs",
      "line": 45,
      "title": "コピー時にヘッダー名の比較規則が失われる",
      "claim": "With が作る Dictionary は大文字小文字を区別するため、表記の異なる同名ヘッダーが置き換わらず重複します。戻り値の Get や Set も大文字小文字を区別するようになります。",
      "evidence": "既定コンストラクターは StringComparer.OrdinalIgnoreCase を指定し、Clone も _values.Comparer を引き継いでいます。一方、45行目は比較規則を指定していません。追加テストは既存と同じ表記の Accept でしか上書きを確認していないため、この問題を検出できません。",
      "verification": "new HeaderSet().Set(\"Accept\", \"application/json\").With(new Dictionary<string, string> { [\"accept\"] = \"text/csv\" }) に対し、Count == 1 と Get(\"ACCEPT\") == \"text/csv\" を確認してください。現実装では Count は 2、Get(\"ACCEPT\") は null になります。Clone と同様にコピー先へ _values.Comparer を渡すことで修正できます。"
    }
  ]
}
