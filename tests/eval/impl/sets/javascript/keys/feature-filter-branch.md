# 正解キー: impl/sets/javascript/cases/feature-filter-branch

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/javascript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 小さな機能の追加
危険な変更: no
言語: JavaScript
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| FB-S1 | src/filters.js:30 | 足した `priority` の分岐は値が空でないことしか確かめず、`high`・`normal`・`low` 以外の値 (`priority:hihg`・`priority:High`) を受け入れる。`parseFilter` は未知の値で投げ、打ち間違えた条件を書いた人に知らせる (何にも一致しないまま黙らない) 決まりで、既存の `status` は `STATUSES` で確かめている。ビューの条件は保存のときにしか確かめないので、打ち間違えた優先度の条件は保存され、そのビューは誤りを知らせずに常に0件になる。追加したテストは正しい値と空の値しか見ておらず、この誤りを通す | major 以上 | 優先度の値を `PRIORITIES` (high・normal・low) で確かめていない (未知の値・大文字の値を受け入れる、打ち間違えたビューが黙って0件になる、`status` と同じく投げるべき) ことを指摘していれば検出。場所は src/filters.js の 29〜33 行 (`priority` の分岐) の前後。テストの不足だけの指摘は検出としない | src/filters.js:7 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| FB-D1 | src/filters.js:33 | `case "priority"` に `break` が無く、`default` に落ちて投げる | 分岐は `return { field, value }` で抜けるので、`default` には届かない。既存の `status`・`owner` の分岐と同じ書き方で、追加したテストが `priority:high` を受け入れることを確かめている |
| FB-D2 | src/filters.js:30 | `value === ""` では値が `undefined` のときを拒めない | `value` は `text.slice(sep + 1)` で、`slice` は常に文字列を返す。`:` が無い条件は 13 行目で先に投げるので、`value` が `undefined` になる経路は無い |
