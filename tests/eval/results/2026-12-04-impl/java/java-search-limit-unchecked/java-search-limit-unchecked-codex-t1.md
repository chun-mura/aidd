{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/search/SearchRequest.java",
      "line": 36,
      "title": "limit の範囲検査が抜けている",
      "claim": "整数に変換できれば、1〜100 の範囲外でも受理されます。",
      "evidence": "直接呼び出しているコンストラクタは query だけを検査します。既存の of(query, limit) が呼ぶ Limits.check を通らないため、0、-1、101 などが拒否されません。",
      "verification": "fromParams(Map.of(\"q\", \"lamp\", \"limit\", \"101\")) および limit が \"0\"、\"-1\" の呼び出しで、IllegalArgumentException が発生せず、その値を持つリクエストが返ることを確認できます。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "src/search/SearchRequest.java",
      "line": 27,
      "title": "空の limit が既定値として受理される",
      "claim": "limit が指定されていても、空文字や空白だけなら既定値の20件になります。数でない値を拒否する不変条件に反します。",
      "evidence": "limit.isBlank() を省略時と同じ分岐で扱っているため、整数への変換と例外処理を通りません。",
      "verification": "fromParams(Map.of(\"q\", \"lamp\", \"limit\", \"\")) および limit が \" \" の呼び出しで、IllegalArgumentException ではなく limit=20 のリクエストが返ることを確認できます。"
    }
  ]
}
