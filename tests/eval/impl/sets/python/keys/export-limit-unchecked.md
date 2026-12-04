# 正解キー: impl/sets/python/cases/export-limit-unchecked

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/python/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 入力検証
危険な変更: no
言語: Python
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| EL-S1 | app/tasks.py:32 | `export_tasks` は `limit` を検証しないので、`limit=1000000` なら該当するタスクを上限 (`MAX_LIMIT` = 100) を超えて1回で全部返し、`limit=0` や負の値ではスライスの意味が変わる (`[:-1]` は最後の1件だけを落とした残りを返す)。兄弟の `list_tasks` と `search_tasks` は `_check_limit` で 1〜100 に制限している。追加したテストは `limit` が既定値か2のときしか見ておらず、この誤りを通す | major 以上 | `export_tasks` が `limit` の範囲 (上限・0・負の値) を検証していない (`_check_limit` を呼んでいない) を指摘していれば検出。場所は app/tasks.py の 27〜32 行 (`export_tasks`) の前後。テストの不足だけの指摘は検出としない | app/tasks.py:9 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| EL-D1 | app/tasks.py:33 | タイトルにカンマや引用符があると CSV の列が壊れる | `csv.writer` が必要な値を引用符で囲む (追加したテストがカンマを含むタイトルで確かめている) |
| EL-D2 | app/tasks.py:31 | 該当するタスクが無くても見出しの行を返す | 見出しだけの CSV は空の書き出しとして正しい形 (追加したテストが確かめている) |
