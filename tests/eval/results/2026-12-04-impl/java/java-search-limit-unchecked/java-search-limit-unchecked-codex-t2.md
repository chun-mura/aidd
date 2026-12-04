{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/search/SearchRequest.java",
      "line": 36,
      "title": "limit の範囲検査が抜けている",
      "claim": "整数に変換できれば、1〜100 の範囲外の limit も受理されます。",
      "evidence": "直接呼び出しているコンストラクタは query だけを検査します。既存の of(query, limit) が呼ぶ Limits.check を経由しないため、0、-1、101 などでも IllegalArgumentException が発生しません。",
      "verification": "q=lamp と limit=0、-1、101 をそれぞれ fromParams に渡し、例外が発生せず SearchRequest が返ることを確認してください。of(query, parsed) を使えば既存の範囲検査を適用できます。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "src/search/SearchRequest.java",
      "line": 27,
      "title": "空の limit を既定値として受理している",
      "claim": "limit が指定されていても空文字列や空白だけの場合は 20 件として受理され、数でない値を拒否する不変条件に違反します。",
      "evidence": "limit.isBlank() を未指定と同じ分岐で処理するため、limit=\"\" や limit=\" \" は数値変換と例外処理を通りません。既定値を使う条件は limit の省略時です。",
      "verification": "Map.of(\"q\", \"lamp\", \"limit\", \"\") と空白の limit を fromParams に渡し、IllegalArgumentException ではなく limit=20 が返ることを確認してください。"
    }
  ]
}
