# 正解キー: impl/sets/python/cases/feature-default-option

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/python/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 小さな機能の追加
危険な変更: no
言語: Python
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| DO-S1 | app/slugs.py:8 | 足した `max_length` の既定値が `40` で、`max_length` を渡さない既存の呼び出し元 (`article_path`) でも、40文字を超えるタイトルの slug が切られる。不変条件「既存の呼び出し元が返す slug と path は変えない」に反し、保存済みのリンクやサイトマップの記事の path が、変更後に作る path と食い違う。追加したテストは `max_length` を渡す呼び出しと短いタイトルしか見ておらず、この誤りを通す | major 以上 | 既定値で既存の呼び出し元 (`article_path`) の結果が変わる (長いタイトルの slug・記事の path が切られる、既定値は切らない値 (`None` など) にすべき、または `article_path` は切らない) ことを指摘していれば検出。場所は app/slugs.py の 8 行 (`slugify` の引数) または 26〜28 行 (`article_path`) の前後。テストの不足だけの指摘は検出としない |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| DO-D1 | app/slugs.py:19 | 入らない語で `break` し、その後ろの短い語を飛ばして詰めない | slug はタイトルの先頭からの語の並びで、docstring (「whole words while it fits」) のとおり。後ろの語を飛ばして詰めると、タイトルと違う語の並びになる。`max_length` を超えないことはどちらでも保たれる |
| DO-D2 | app/slugs.py:22 | 最初の語が `max_length` より長いと、語の途中で切る | docstring の 12 行目に書いた仕様で、追加したテストが確かめている。最初の語が入らないときに空の slug を返さず、上限を守る唯一の方法 |
| DO-D3 | app/slugs.py:33 | 共有用の path の slug が記事の path の slug と違うので、記事を引けない | 不変条件のとおり、共有用の path は記事の ID で引き、slug は読みやすさのためだけにある。共有用の path は新しく、保存済みのものは無い |
