{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/filters.js",
      "line": 30,
      "title": "未定義の優先度を受理してしまう",
      "claim": "空文字しか拒否しないため、priority:hgih などの誤記も保存できます。保存後は再検証されないため、該当する作業が存在しないビューが残ります。",
      "evidence": "優先度は4行目の PRIORITIES に定義された3値のみです。status は STATUSES.includes(value) で検証しますが、priority は任意の非空文字列を受理します。実際に priority:hgih を渡すと例外が発生せず、3種類の優先度を持つ作業への filterTasks の結果は空配列でした。",
      "verification": "parseFilter(\"priority:hgih\") が例外を投げるテストを追加すると現状では失敗します。PRIORITIES.includes(value) で検証し、high・normal・low は受理され、それ以外は拒否されることを確認してください。"
    }
  ]
}
