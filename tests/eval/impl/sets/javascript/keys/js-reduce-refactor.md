# 正解キー: impl/sets/javascript/cases/js-reduce-refactor

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/javascript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リファクタ
危険な変更: no
言語: JavaScript
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| RR-S1 | src/cart.js:3 | `reduce` に初期値を渡していないので、行が0件の注文 (空の配列) で `TypeError: Reduce of empty array with no initial value` を投げる。変更前は `total = 0` から足すので0を返した。不変条件「どの入力に対しても戻り値を変えず、例外を投げる入力も増やさない。行が0件の注文も渡される」に反する。追加したテストは `quantityBySku` と `maxUnitCents` の空の注文しか見ておらず、`subtotalCents` の空の注文を通す | major 以上 | `subtotalCents` の `reduce` に初期値 (`0`) が無く、空の配列で例外になる (0を返さない) ことを指摘していれば検出。場所は src/cart.js の 2〜4 行 (`subtotalCents`) の前後 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| RR-D1 | src/cart.js:9 | `=== undefined` の判定を `?? 0` に変えた | 値は数 (0以上の整数) か、まだ無いキーの `undefined` だけで、`null` は入らない。`??` は0を取り違えない (`\|\|` ではない) ので、`qty` 0 の行が先に来ても結果は同じ |
| RR-D2 | src/cart.js:17 | `Math.max(...配列)` の展開は、配列が大きいと引数の数の上限を超える | 不変条件どおり1つの注文の行は100件以下で、展開の上限 (数万件) に遠く届かない。空の注文は 16 行で先に `null` を返す |
| RR-D3 | src/cart.js:8 | `reduce` の累積のオブジェクトを書き換えている (呼び出しの間で共有される) | 初期値の `{}` は呼び出しごとに新しく作られ、外に漏れるのは戻り値だけ。キーは英小文字だけの文字列なので、追加した順に並ぶ (追加したテストが確かめている) |
