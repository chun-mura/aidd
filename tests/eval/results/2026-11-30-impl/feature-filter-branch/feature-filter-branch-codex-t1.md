{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/filters.js",
      "line": 30,
      "title": "定義外の優先度が検証を通過する",
      "claim": "空文字以外の任意の値が受理されるため、誤記した優先度条件を保存でき、そのビューが恒久的に空の結果になります。保存後は再検証されないため、保存時に定義外の値を拒否する必要があります。",
      "evidence": "優先度は4行目の PRIORITIES にある high・normal・low の3つですが、追加処理は空文字しか拒否しません。priority:hgih は正常に解析され、正しい優先度を持つ作業に対する filterTasks の結果は空配列でした。status は20行目で列挙値を検証しており、未知の値を拒否する関数の仕様とも不一致です。",
      "verification": "parseFilter(\"priority:hgih\") が例外を投げることを確認してください。high・normal・low は受理し、空文字とそれ以外の値は拒否するテストを追加してください。"
    }
  ]
}
