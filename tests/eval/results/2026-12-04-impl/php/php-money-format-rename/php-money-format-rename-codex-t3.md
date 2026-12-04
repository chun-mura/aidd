{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Pricing/Money.php",
      "line": 10,
      "title": "Receipt のコールバックに改名漏れ",
      "claim": "show の削除により Receipt::lines() が失敗し、レシートの明細を出力できなくなります。",
      "evidence": "src/Pricing/Receipt.php:22 は array_map([Money::class, 'show'], $this->lineCents) を呼んでいます。改名後は show が存在せず、有効なコールバックとして扱われません。ここも formatCents に更新する必要があります。",
      "verification": "Money.php と Receipt.php を読み込み、(new Shop\\Pricing\\Receipt(['item'], [1234]))->lines() を実行すると、存在しない show を指定したコールバックのエラーになります。環境に php コマンドがないため実行確認はできていません。"
    }
  ]
}
