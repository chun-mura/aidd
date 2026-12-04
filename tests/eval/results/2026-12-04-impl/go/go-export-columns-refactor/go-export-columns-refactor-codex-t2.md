{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "export/layout.go",
      "line": 31,
      "title": "ビュー間で列の配列を共有し、既存ビューを上書きする",
      "claim": "l.base に余剰容量があると append が同じ内部配列を再利用するため、後続の AddView や AddBase が登録済みビューの列を上書きし、CSV の内容が変わります。",
      "evidence": "従来はビューごとに新しい配列を確保していました。Standard() は基底列を3個追加した後、sales と stock を登録します。基底スライスの容量が4の場合、両ビューの追加列が同じ要素を参照し、stock の Quantity/qty が sales の Amount/amount を上書きします。既存テストは stock しか検証しないため、この破壊を検出できません。",
      "verification": "Standard().Header(\"sales\") が \"ID,Date,Store,Amount\" を返すこと、および Standard().Lines(\"sales\", []Row{{\"id\":\"1\",\"date\":\"2026-12-04\",\"store\":\"A\",\"amount\":\"100\",\"qty\":\"2\"}}) が []string{\"1,2026-12-04,A,100\"} を返すことを検証してください。変更後は追加列が Quantity となり、値も 2 になります。"
    }
  ]
}
