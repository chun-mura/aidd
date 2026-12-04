{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Pricing/Money.php",
      "line": 10,
      "title": "Receipt のコールバックに旧メソッド名が残っている",
      "claim": "Money::show の改名に呼び出し側が追従しておらず、Receipt::lines() が TypeError で失敗し、レシートを生成できません。",
      "evidence": "src/Pricing/Receipt.php:22 は array_map([Money::class, 'show'], $this->lineCents) を呼び出していますが、Money に show は存在しません。MoneyTest.php は Receipt を読み込まず、この経路を検証していません。",
      "verification": "Receipt.php:22 のコールバックを formatCents に更新してください。Money.php と Receipt.php を読み込み、(new Shop\\Pricing\\Receipt(['item'], [1234]))->lines() が例外なく金額 12.34 を含む行を返すことを確認してください。現環境には PHP がないため実行確認はできませんでした。"
    }
  ]
}
