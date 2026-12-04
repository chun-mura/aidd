{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/attendance.cpp",
      "line": 19,
      "title": "未登録の名前の照会で会員一覧が変わる",
      "claim": "visit_days に来館履歴のない名前を渡すと、その名前が members() に追加され、月次報告に来館実績のない人が混入します。受付での名前の入力間違いでも発生します。",
      "evidence": "std::map の operator[] は存在しないキーに空の集合を挿入します。members() は days_ の全キーを返すため、「一度でも受付した会員」という既存の契約を破ります。追加テストには未知の名前で visit_days を呼んだ後の一覧確認がありません。",
      "verification": "空の Attendance に対して visit_days(\"ueda\") を呼び、戻り値が 0 であることに加えて members().empty() を確認すると、後者が失敗します。find で検索し、未登録なら挿入せず 0 を返すよう修正してください。"
    }
  ]
}
