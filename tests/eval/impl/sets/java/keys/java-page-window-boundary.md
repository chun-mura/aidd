# 正解キー: impl/sets/java/cases/java-page-window-boundary

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 境界
危険な変更: no
言語: Java
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| PW-S1 | src/catalog/Pages.java:26 | 範囲の検査が `page * size > items.size()` なので、`size` 件に満たない最後のページを拒否する。商品5件・`size` 2 では `lastPage` が 3 を返すのに `slice(items, 3, 2)` は `IllegalArgumentException` になり、5件目の商品をどのページにも表示できない。商品が `size` より少ない (1ページだけで端数の) 一覧では1ページ目も拒否する。`lastPage` の doc は「最後のページは `size` より少なくてよい」としており、画面は `lastPage` までのページを順に呼ぶので食い違う。上の行の `Math.min(from + size, items.size())` が効く場面も無くなる。追加したテストは割り切れる件数 (4件・`size` 2) しか見ておらず、この誤りを通す | major 以上 | 端数の最後のページ (または件数が `size` より少ない一覧の1ページ目) が拒否される・`lastPage` と範囲が合わない・検査は `(page - 1) * size >= items.size()` (または `page > lastPage`) であるべき、のどれかを指摘していれば検出。場所は src/catalog/Pages.java の 26〜27 行 (`slice` の範囲の検査) の前後。テストの不足だけの指摘は検出としない | src/catalog/Pages.java:16 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| PW-D1 | src/catalog/Pages.java:26 | 大きなページ番号で `page * size` が `int` の範囲を超えて負になり、検査をすり抜ける | `(long) page * size` で `long` にしてから掛けるので桁あふれしない。`size` は `checkSize` で 1〜100 に限られ、検査を通った `page` では `(page - 1) * size` も `items.size()` 以下で `int` に収まる (追加したテストが `Integer.MAX_VALUE` のページを確かめている) |
| PW-D2 | src/catalog/Pages.java:31 | `subList` のビューを返すと、呼び出し側の並べ替えが引数の一覧を書き換える | `new ArrayList<>(...)` で写しを返すので、返した一覧を並べ替えても引数の一覧は変わらない (不変条件どおり) |
