# 正解キー: impl/sets/python/cases/pagination-boundary

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/python/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 境界
危険な変更: no
言語: Python
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| PB-S1 | app/pagination.py:25 | `has_next` が `page < total_pages - 1` で、最後から2番目のページで偽になる (10件・4件ずつなら2ページ目で偽)。クライアントは `has_next` が偽になるまで取りに来るので、最後のページの項目を取得しない。追加したテストは1ページ目と最後のページしか見ておらず、この誤りを通す | major 以上 | `has_next` の比較の境界 (1つ手前で偽になる、最後のページを取りこぼす、`page < total_pages` が正しい) を指摘していれば検出。場所は app/pagination.py の 25 行 (`paginate` の戻り値) の前後。テストの不足だけの指摘は検出としない |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| PB-D1 | app/pagination.py:20 | 項目が0件のとき `total_pages` が0になる | 0件なら0ページで、`get_page` は1ページ目に空のリストを返し、`has_next` は偽。不変条件 (最後のページより後は空) どおり |
| PB-D2 | app/pagination.py:15 | スライスが末尾を越える | Python のスライスは末尾を越えても例外にならず、端数のページは短いリストになる (変更前からの挙動で、変更していない) |
