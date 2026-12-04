{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "export/layout.go",
      "line": 31,
      "title": "ビュー間で列の配列を共有し、既存の出力を上書きする",
      "claim": "l.base に余剰容量があると append が基底配列を再利用するため、後から追加したビューの列が既存ビューの列を上書きします。Header と Lines の出力が変わり、CSV の内容を維持する不変条件に違反します。",
      "evidence": "export/standard.go は基本列を3個追加した後、sales に Amount、stock に Quantity を追加します。基本列の容量が4の場合、両ビューの追加列は同じ配列要素を参照し、stock の登録で sales の Amount/amount が Quantity/qty に置き換わります。既存の TestStandardStock は stock だけを確認するため、この破壊を検出しません。変更前はビューごとに新しい配列を確保していました。",
      "verification": "Standard().Header(\"sales\") が \"ID,Date,Store,Amount\" になることを確認してください。また、amount=\"100\"、qty=\"2\" の行を sales で出力すると、末尾が期待する \"100\" ではなく \"2\" になります。ビューごとに独立した配列を確保すれば解消します。"
    }
  ]
}
