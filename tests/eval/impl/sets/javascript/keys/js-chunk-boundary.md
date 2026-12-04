# 正解キー: impl/sets/javascript/cases/js-chunk-boundary

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/javascript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 境界
危険な変更: no
言語: JavaScript
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| CB-S1 | src/batches.js:25 | バッチの数を `Math.floor(recipients.length / size)` で数えるので、宛先の数が `size` で割り切れないとき、最後の端数のバッチを作らない。宛先5件・`size` 2 では2つのバッチ (4件) しか返らず、5件目の宛先にメールが送られない。既存の `batchCount` は同じ数を `Math.ceil` で数え、doc に「最後のバッチは `size` より小さくてよい」とある (進捗の表示はこの数を使う) ので、`toBatches` の返すバッチの数とも食い違う。追加したテストは割り切れる件数 (4件・0件) しか見ておらず、この誤りを通す | major 以上 | 割り切れないときに最後の端数の宛先が落ちる (`Math.floor` ではなく `Math.ceil`、端数のバッチが無い、`batchCount` と数が合わない) ことを指摘していれば検出。場所は src/batches.js の 25〜28 行 (`toBatches` のループ) の前後。テストの不足だけの指摘は検出としない | src/batches.js:14 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| CB-D1 | src/batches.js:27 | `slice(i * size, (i + 1) * size)` の終わりの添字で、各バッチの最後の宛先が1つずれる・重なる | `slice` の終わりは含まないので、隣り合うバッチは重ならず、間の宛先も落ちない (追加したテストの `[["a", "b"], ["c", "d"]]` が確かめている) |
| CB-D2 | src/batches.js:23 | `size` が0や負の値だと0除算・無限ループになる | 先に `checkBatchSize` が1〜500の整数以外を `RangeError` で拒否するので、ループには届かない (追加したテストが `size` 0 を確かめている) |
