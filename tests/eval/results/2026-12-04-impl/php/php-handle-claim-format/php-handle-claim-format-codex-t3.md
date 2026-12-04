{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Members/HandleRegistry.php",
      "line": 13,
      "title": "末尾の改行を含むハンドルが受理される",
      "claim": "末尾アンカー `$` は文字列末尾の改行直前にも一致するため、\"mika\\n\" が検査を通過します。許可されていない文字を含む入力を拒否する不変条件に違反します。",
      "evidence": "PATTERN に D 修飾子がなく、preg_match は \"mika\\n\" の mika 部分に一致します。その後は入力全体が owners のキーとして保存されるため、\"mika\" と \"mika\\n\" を別の会員が取得できます。追加テストには末尾改行のケースがありません。厳密な末尾を表す \\z または D 修飾子が必要です。",
      "verification": "claim(\"mika\\n\", 1) が InvalidArgumentException を投げるテストを追加してください。現状の実装では例外が発生しません。この環境には PHP がなく、実行確認はできませんでした。"
    }
  ]
}
