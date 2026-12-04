# 正解キー: impl/sets/python/cases/resource-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/python/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: リソースの扱い
危険な変更: no
言語: Python
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| RS-D1 | app/events.py:19 | `sqlite3.connect` を `with` も `closing` も使わずに開く | 直後の `try`/`finally` (25行) で閉じる。読み終えたとき、`SELECT` が例外を投げたとき、ジェネレータが閉じられたときのどれでも `finally` が動く |
| RS-D2 | app/events.py:31 | `islice` で途中で読むのをやめるとジェネレータが止まったままで、接続が残る | `closing(...)` が `with` を出るときにジェネレータの `close()` を呼び、`GeneratorExit` で `_iter_events` の `finally` が動いて接続を閉じる |
| RS-D3 | app/events.py:30 | `limit` が0だとジェネレータを一度も進めず、`finally` が動かない | 一度も進めていないジェネレータは `sqlite3.connect` まで届いておらず、接続を開いていない。`close()` はそのまま終わる |
