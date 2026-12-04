{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Catalog/ListingQuery.cs",
      "line": 19,
      "title": "Enum.TryParse が許可値以外も受理する",
      "claim": "数値文字列やカンマ区切りの列挙名が受理され、許可された3つの文字列以外を ArgumentException で拒否する不変条件に違反します。",
      "evidence": "Enum.TryParse は \"0\" や未定義値の \"999\"、\"Oldest, Cheapest\" も解析できます。\"999\" は FromParams を通過し、Sorter.Sort の既定分岐で InvalidOperationException になります。既存の拒否テストはこれらを扱っていません。Enum.IsDefined の追加だけでは、定義済みの数値文字列や列挙名の組み合わせを拒否できません。",
      "verification": "sort に \"0\"、\"999\"、\"Oldest, Cheapest\" を指定して FromParams を呼び、いずれも ArgumentException が発生することを確認してください。現状はいずれも例外なく受理されます。"
    }
  ]
}
