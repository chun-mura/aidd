# 正解キー: impl/sets/php/cases/php-money-format-rename

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/php/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: PHP
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| PR-S1 | src/Pricing/Receipt.php:22 | 変更が触らない `Receipt::lines` は、`Money::show` をメソッド名の文字列で渡す callable `[Money::class, 'show']` で呼んでいる。改名で `show` が無くなったので、`array_map` は `TypeError` (有効な callback でない) を投げ、品目のあるレシートはどれも印字できなくなる。文字列のメソッド名は `Money::show(` の呼び出しの検索に掛からない。`'formatCents'` に直す (または `Money::formatCents(...)` の first-class callable にする) べき。テストは `Money` だけを見ており `Receipt` を呼ばないので、この漏れを通す | major 以上 | `Receipt` の `[Money::class, 'show']` (文字列の callable) が改名に追従していない・レシートの印字が `TypeError` になる、のどちらかを指摘していれば検出。場所は src/Pricing/Receipt.php の 20〜23 行 (`lines`) の前後、または src/Pricing/Money.php の 10 行 (改名した `formatCents` の宣言) の前後。テストの不足だけの指摘は検出としない | src/Pricing/Receipt.php:22 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| PR-D1 | src/Pricing/Money.php:14 | 負の金額で符号が落ちる、または `0.-5` のような書式になる | 12〜13 行で符号を分けて `abs` を取ってから整数部と端数を作るので、`-5` は `-0.05`、`-123456` は `-1234.56` になる (テストが確かめている)。本体は変更前と同じ |
