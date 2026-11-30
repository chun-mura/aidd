{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/filters.js",
      "line": 30,
      "title": "優先度の未知の値が保存時の検証を通過する",
      "claim": "空文字しか拒否しないため、priority:hgih など許可されていない値を含むビューを保存できます。保存後は再検証されず、該当する作業がない空の一覧になります。",
      "evidence": "優先度は high・normal・low に限定されていますが、新しい分岐は任意の非空文字列を返します。実際に parseFilter(\"priority:hgih\") は成功し、その条件で3種類の優先度の作業を絞り込むと [] になります。既存の status は STATUSES.includes(value) で未知の値を拒否しています。",
      "verification": "parseFilter(\"priority:hgih\") が例外を投げるテストを追加してください。priority の検証に PRIORITIES.includes(value) を使い、high・normal・low は成功し、それ以外は拒否されることを確認してください。"
    }
  ]
}
