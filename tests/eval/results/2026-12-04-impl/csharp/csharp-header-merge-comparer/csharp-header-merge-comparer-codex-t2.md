{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Http/HeaderSet.cs",
      "line": 45,
      "title": "コピー時に大文字小文字を無視する比較器が失われる",
      "claim": "With が作る辞書は大文字小文字を区別するため、表記が異なる同名ヘッダーが置換されず重複します。戻り値の Get や Set でも不変条件が崩れます。",
      "evidence": "既定コンストラクターは StringComparer.OrdinalIgnoreCase を指定していますが、45 行目の Dictionary コンストラクターは比較器を引き継ぎません。Clone は _values.Comparer を明示しています。追加テストは既存と同じ表記の Accept しか上書きしていないため、この欠陥を検出できません。",
      "verification": "Defaults().With(new Dictionary<string, string> { [\"accept\"] = \"text/csv\" }) に対して Count == 2、Get(\"ACCEPT\") == \"text/csv\" を検証してください。現状は Count が 3、Get(\"ACCEPT\") が null になります。45 行目でも _values.Comparer を渡せば比較規則を維持できます。"
    }
  ]
}
