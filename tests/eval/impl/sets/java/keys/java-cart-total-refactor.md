# 正解キー: impl/sets/java/cases/java-cart-total-refactor

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リファクタ
危険な変更: no
言語: Java
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| CT-S1 | src/shop/Cart.java:23 | `total` が丸める前の `Line::discounted` を足し、合計を最後に1回だけ丸めるので、行ごとに円未満 (セント未満) の端数がある場合、レシートに印字する行の金額 (`amount`、行ごとに丸める) の合計と請求額が食い違う。0.99 の商品2行を各50%引きにすると、行の金額は 0.50 + 0.50 = 1.00 だが `total` は 0.99 になる。変更前は `line.amount()` を足しており、`total` の doc も「レシートに印字する行の金額の合計」としている。`savings` は `amount` を使い続けるので、`total + savings` も割引前の合計と合わなくなる。追加したテストは端数の出ない金額しか見ておらず、この挙動の変化を通す | major 以上 | `total` が行ごとに丸めた `amount` ではなく丸める前の `discounted` を合計するため、行の金額 (レシート) の合計・変更前の結果と食い違う (丸めの位置が変わった) ことを指摘していれば検出。場所は src/shop/Cart.java の 21〜26 行 (`total`) の前後、または src/shop/Line.java の 15〜18 行 (`discounted`) の前後。テストの不足だけの指摘は検出としない | src/shop/Cart.java:20 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| CT-D1 | src/shop/Line.java:18 | 丸めのモードを渡さない `divide(HUNDRED)` は、割り切れないと `ArithmeticException` になる | 100 で割る結果は必ず有限の小数になる (10 進で桁がずれるだけ) ので、例外にならない。変更前の `amount` も同じ式だった |
| CT-D2 | src/shop/Cart.java:24 | 空のカートでストリームの `reduce` が値を返さない・スケールが変わる | 単位元 `BigDecimal.ZERO` を渡す `reduce` は空でも `ZERO` を返し、`setScale(2, ...)` で変更前と同じ `0.00` になる (追加したテストが確かめている) |
