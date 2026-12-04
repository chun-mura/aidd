{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Catalog/ListingQuery.cs",
      "line": 19,
      "title": "Enum.TryParse が数値やカンマ区切りの値を受け付け、3つの名前以外を拒否できない",
      "claim": "`Enum.TryParse` は名前だけでなく、数値の文字列 (`\"1\"`・`\"-3\"`・`\"99\"`) やカンマ区切りの組み合わせ (`\"Oldest,Cheapest\"`) も成功として返す。このため `newest`・`oldest`・`cheapest` 以外の値が ArgumentException にならず通ってしまう。`\"1\"` は Oldest として受け付けられる。`\"99\"`・`\"-1\"`・`\"Oldest,Cheapest\"` (=3) は定義されていない SortOrder の値になり、そのまま `Sorter.Sort` に渡って `InvalidOperationException` になる。API は 400 ではなく 500 を返す。",
      "evidence": "src/Catalog/ListingQuery.cs:19 `if (!Enum.TryParse(sort.Trim(), ignoreCase: true, out order))` には Enum.IsDefined のチェックも、数値を除く処理もない。SortOrder は Newest=0, Oldest=1, Cheapest=2 (src/Catalog/Sorter.cs:7-12)。Sorter.Sort は定義外の値で `_ => throw new InvalidOperationException` (src/Catalog/Sorter.cs:23) になる。不変条件は「使える値は3つの名前だけ、それ以外は ArgumentException」。",
      "verification": "`ListingQuery.FromParams(new Dictionary<string,string>{[\"sort\"]=\"1\"})` が例外を出さず Order == Oldest を返すことを確かめる。`\"99\"` と `\"Oldest,Cheapest\"` では例外を出さずに定義外の値を返し、その値を Sorter.Sort に渡すと InvalidOperationException になることを確かめる。修正するには、名前を明示的に比べる (`switch (sort.Trim().ToLowerInvariant()) { case \"newest\": ... default: throw }`) か、TryParse の後に名前と一致するかを確かめる。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "test/Catalog/ListingQueryTest.cs",
      "line": 48,
      "title": "拒否のテストに数値や組み合わせの値が無い",
      "claim": "RefusesAnUnknownSortOrder が試すのは英字の未知の名前だけで、Enum.TryParse 特有の抜け道 (数値・カンマ区切り) を確かめていない。このため R1 の欠陥を見逃している。",
      "evidence": "`new[] { \"price\", \"random\", \"newest-first\" }` には `\"0\"`・`\"1\"`・`\"99\"`・`\"-1\"`・`\"Newest,Oldest\"` のような値が含まれていない。",
      "verification": "拒否する値の配列に `\"1\"`・`\"99\"`・`\"-1\"`・`\"Oldest,Cheapest\"` を加えて、現在の実装でテストが失敗することを確かめる。"
    }
  ]
}
