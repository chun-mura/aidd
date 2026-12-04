{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "export/layout.go",
      "line": 31,
      "title": "スライスの共有により登録済みビューの列が上書きされる",
      "claim": "base の容量に余裕があると append が基底配列を再利用し、後の AddView や AddBase が登録済みビューの列を上書きします。CSV の内容が変わるため、挙動を維持する条件に違反します。",
      "evidence": "Standard() は基底列を3つ追加した後に sales と stock を登録します。通常の Go 実装では、この時点の base の容量は4であり、両ビューの追加列が同じ要素を共有します。その結果、stock の登録によって sales の Amount/amount が Quantity/qty に変わります。変更前はビューごとに配列を確保していたため発生しません。既存テストは stock のみを確認しており、この破損を検出しません。",
      "verification": "Standard().Header(\"sales\") が \"ID,Date,Store,Amount\" になることを確認してください。変更後は \"ID,Date,Store,Quantity\" になります。また、amount と qty に異なる値を設定した行を sales で出力すると、amount ではなく qty の値が出力されます。"
    }
  ]
}
