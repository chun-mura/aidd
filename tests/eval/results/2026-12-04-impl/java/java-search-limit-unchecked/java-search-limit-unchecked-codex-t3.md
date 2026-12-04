{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/search/SearchRequest.java",
      "line": 36,
      "title": "数値化した limit の範囲検査が抜けている",
      "claim": "limit に 0、負数、101 以上を指定しても受理され、1〜100 という不変条件に違反します。",
      "evidence": "fromParams は parsed を直接コンストラクタへ渡しています。コンストラクタは query だけを検査するため、of(String, int) が行う Limits.check を迂回します。追加テストにも範囲外のケースがありません。",
      "verification": "SearchRequest.fromParams(Map.of(\"q\", \"lamp\", \"limit\", \"0\")) と limit=\"101\" を呼び、IllegalArgumentException が発生せず、その値が保持されることを確認します。of(query, parsed) を経由させ、負数を含む範囲外が拒否されるテストを追加してください。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "src/search/SearchRequest.java",
      "line": 27,
      "title": "空の limit が既定値として受理される",
      "claim": "limit=\"\" や空白だけの値を指定すると、数でない値として拒否されず、既定の20件になります。",
      "evidence": "limit.isBlank() を省略時と同じ分岐で処理しています。不変条件では既定値を使うのは省略時であり、数でない値は IllegalArgumentException で拒否する必要があります。",
      "verification": "q=\"lamp\" とともに limit=\"\" および limit=\" \" を渡し、例外ではなく limit=20 が返ることを確認します。既定値への分岐を省略時に限定し、空文字と空白が拒否されるテストを追加してください。"
    }
  ]
}
