{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Pricing/Money.php",
      "line": 10,
      "title": "レシートのコールバックに改名漏れ",
      "claim": "Money::show を削除した一方、Receipt::lines() が旧名を参照しているため、レシート生成時に TypeError が発生します。",
      "evidence": "src/Pricing/Receipt.php:22 の array_map([Money::class, 'show'], $this->lineCents) が残っています。変更後の Money には show が存在せず、有効なコールバックになりません。MoneyTest.php は Receipt::lines() を呼ばないため、この不具合を検出できません。",
      "verification": "Money.php と Receipt.php を読み込み、(new Shop\\Pricing\\Receipt(['item'], [1234]))->lines() を実行すると、存在しない show を参照するコールバックで失敗します。現在の環境には PHP がないため、実行確認はできていません。"
    }
  ]
}
