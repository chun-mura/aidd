{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Http/HeaderSet.cs",
      "line": 45,
      "title": "コピー時に大文字小文字を無視する比較器が失われる",
      "claim": "With が返す HeaderSet は大文字小文字を区別するため、表記の異なる同名ヘッダーが置換されず、重複して追加されます。Get や Set の動作も不変条件に違反します。",
      "evidence": "Dictionary(_values) は元の比較器を引き継ぎません。既定のコンストラクターは StringComparer.OrdinalIgnoreCase を使い、Clone も _values.Comparer を明示していますが、With は省略しています。追加されたテストは同じ表記の Accept だけを上書きするため、この欠陥を検出できません。",
      "verification": "Defaults().With(new Dictionary<string, string> { [\"accept\"] = \"text/csv\" }) に対し、Count == 2 と Get(\"ACCEPT\") == \"text/csv\" を確認してください。現実装では Count は 3、Get(\"ACCEPT\") は null になります。コピー時に _values.Comparer を渡すことで修正できます。"
    }
  ]
}
