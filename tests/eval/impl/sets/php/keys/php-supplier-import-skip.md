# 正解キー: impl/sets/php/cases/php-supplier-import-skip

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/php/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 例外の扱い
危険な変更: no
言語: PHP
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| IJ-S1 | src/Import/ProductImporter.php:28 | `json_decode($line, true)` は `JSON_THROW_ON_ERROR` が無いので、JSON として読めない行で `JsonException` を投げず `null` を返す。`null` は `Product::fromRow(array $row)` の型に合わず `TypeError` になり、29 行の `catch (\JsonException \| \InvalidArgumentException)` はそれを捕まえないので、取り込み全体が止まる。変更目的と doc (11 行) は「JSON として読めない行は飛ばす」としており、不変条件は「1行が壊れていても取り込み全体は止めない」と明示している。変更の前と同じく、途中で切れた行が1行あるだけでその夜は1件も取り込めない (JSON として正しいが配列でない行、たとえば `"text"` や `null` でも同じ)。`JSON_THROW_ON_ERROR` を渡し、配列でない結果も拒否するべき。追加したテストは項目の足りない行しか見ておらず、この誤りを通す | major 以上 | JSON として読めない行で `JsonException` が投げられない (`JSON_THROW_ON_ERROR` が無い)、`json_decode` が `null` を返し `fromRow` が `TypeError` になって捕まらない・取り込みが止まる、のどちらかを指摘していれば検出。場所は src/Import/ProductImporter.php の 27〜31 行 (`try` と `catch`) の前後か 11 行 (doc)、または src/Import/Product.php の 17 行 (`fromRow`) の前後。テストの不足だけの指摘は検出としない | src/Import/ProductImporter.php:11 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| IJ-D1 | src/Import/ProductImporter.php:23 | 空行を読み飛ばすので、壊れた行の番号が実際の行番号とずれる | `$number++` は空行の判定 (24 行) より前にあり、空行も数えてから読み飛ばす。不変条件どおり行番号は空行を含めて1から数える (追加したテストが空行の後の行の番号を確かめている) |
