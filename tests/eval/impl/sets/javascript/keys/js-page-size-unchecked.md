# 正解キー: impl/sets/javascript/cases/js-page-size-unchecked

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/javascript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 入力検証
危険な変更: no
言語: JavaScript
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| PS-S1 | src/catalog.js:28 | `searchProducts` は `checkPage` だけを呼び、`pageSize` を検証しない (`checkPageSize` を呼ばない)。API の層はクエリ文字列の値をそのまま渡すので、`pageSize=1000` なら該当する商品を上限 (`MAX_PAGE_SIZE` = 50) を超えて1回で全部返し、負の値では `slice` の意味が変わり (`-1` で最後の1件だけを落とした残りを返す)、数でない値 (`NaN`) や0では黙って空のページを返す。兄弟の `listProducts` は `checkPageSize` で1〜50に制限している。追加したテストは `pageSize` が既定値・1・2のときしか見ておらず、この誤りを通す | major 以上 | `searchProducts` が `pageSize` の範囲 (上限・0・負の値・整数でない値) を検証していない (`checkPageSize` を呼んでいない) ことを指摘していれば検出。場所は src/catalog.js の 27〜32 行 (`searchProducts`) の前後。テストの不足だけの指摘は検出としない | src/catalog.js:1 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| PS-D1 | src/catalog.js:30 | 空の検索語 (`""`) がすべての商品に当たる | 不変条件どおり、空の検索語は全商品に当たる (`includes("")` は常に真)。返るのは1ページ分だけ (追加したテストが確かめている) |
| PS-D2 | src/catalog.js:32 | 該当する商品の数を超えたページで、範囲外を読む・例外になる | `slice` は範囲外の開始位置に空の配列を返す。`listProducts` と同じ扱いで、最後のページの次は空のページになる |
