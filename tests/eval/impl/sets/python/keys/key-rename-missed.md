# 正解キー: impl/sets/python/cases/key-rename-missed

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/python/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: Python
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| KR-S1 | app/json_export.py:7 | `build_settings` の返すキーを `row_limit` に改名したが、差分に無い `app/json_export.py` は `settings.get("max_rows")` のまま。`run_export` は `build_settings` の辞書を `export_json` に渡すので、`get` は黙って `None` を返し、`rows[:None]` で上限が効かず全行を出力する (CSV だけ上限が効く)。`test_export_json_caps_rows` は旧名のキーで辞書を手で作るので、この漏れを通す | major 以上 | JSON の出力 (`export_json`・app/json_export.py) が旧名 `max_rows` を読み続けていて、改名後は上限が効かない (None になる・全行が出る) ことを指摘していれば検出。テストが旧名の辞書を使っていることだけの指摘は検出としない | app/export.py:11 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| KR-D1 | app/settings.py:10 | `raw.get("max_rows", ...)` に旧名が残っている | 読んでいるのは設定ファイルのキーで、不変条件どおり利用者が書くキーは `max_rows` のまま。改名するのは `build_settings` が返す辞書のキーだけ |
| KR-D2 | app/csv_export.py:5 | `settings["row_limit"]` が `KeyError` になりうる | `build_settings` は常に `row_limit` を入れて返す (docstring・`test_build_settings_defaults`)。CSV の経路は改名済み |
