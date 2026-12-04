{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Pricing/Receipt.php",
      "line": 22,
      "title": "Receipt::lines が旧名 'show' を callable 文字列で参照したまま",
      "claim": "Receipt::lines() は今も `[Money::class, 'show']` を array_map に渡している。Money::show はこの差分で削除されたため、レシートの行を印字した時点で TypeError (array_map(): Argument #1 ($callback) must be a valid callback, class Shop\\Pricing\\Money does not have a method \"show\") になり、レシートが印字できなくなる。「挙動は変えない」という変更目的にも、印字書式の不変条件にも反する。",
      "evidence": "src/Pricing/Receipt.php:22 `$prices = array_map([Money::class, 'show'], $this->lineCents);`。src/Pricing/Money.php で定義されているのは formatCents と formatTotal だけで、show は存在しない。メソッド名が文字列の中にあるので、`Money::show(` を探す grep や IDE のリネームでは見つからない。",
      "verification": "'show' を 'formatCents' に直す (または `Money::formatCents(...)` という first-class callable を使う)。そのうえで `(new \\Shop\\Pricing\\Receipt(['A'], [1234]))->lines()` を実行し、例外が出ずに価格欄が '12.34' になることを確かめる。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "tests/MoneyTest.php",
      "line": 17,
      "title": "Receipt の印字経路を通すテストが無い",
      "claim": "テストは Money を直接呼ぶものだけなので、R1 の壊れ方を見つけられない。このままでもテストは通るが、レシート印字は実行時に落ちる。",
      "evidence": "テストファイルは tests/MoneyTest.php だけで、Receipt::lines() を呼ぶテストが無い。",
      "verification": "Receipt::lines() の出力 (str_pad で揃えた行の文字列) を確かめるテストを足し、修正前は失敗して修正後は通ることを確認する。"
    }
  ]
}
