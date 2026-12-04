{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/attendance.cpp",
      "line": 19,
      "title": "未登録名の照会で月次報告の会員が増える",
      "claim": "来館歴のない名前で visit_days を呼ぶと、その名前が members() に追加されます。受付での入力間違いだけで月次報告に架空の会員が混入します。",
      "evidence": "days_[member] はキーが存在しなければ空の集合を挿入します。members() は days_ の全キーを返すため、ヘッダーの「一度以上受付した会員」という契約を破ります。既存テストは未知の名前について came_on のみを確認しており、この副作用を検出しません。",
      "verification": "空の Attendance に対し visit_days(\"ueda\") が 0 を返すことを確認した後、members().empty() を検証すると失敗します。find で検索し、未登録なら挿入せず 0 を返すよう修正してください。"
    }
  ]
}
