{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/attendance.cpp",
      "line": 19,
      "title": "未登録の名前の照会で会員一覧が変わる",
      "claim": "来館履歴のない名前を visit_days で照会すると、その名前が members() に追加され、月次報告に来館していない人が含まれます。受付での入力ミスでも発生します。",
      "evidence": "days_[member] はキーが存在しない場合に空の集合を挿入します。members() は days_ の全キーを返すため、「一度以上来館した会員」という仕様を破ります。既存テストは未登録名に対して came_on しか呼んでおらず、この副作用を検出しません。",
      "verification": "空の Attendance に visit_days(\"ueda\") を呼び、戻り値が 0 で、呼び出し後も members().empty() が true であることを確認してください。現在の実装では後者が false になります。find で検索し、未登録なら挿入せず 0 を返すよう修正してください。"
    }
  ]
}
