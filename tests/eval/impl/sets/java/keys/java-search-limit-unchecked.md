# 正解キー: impl/sets/java/cases/java-search-limit-unchecked

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 入力検証
危険な変更: no
言語: Java
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| SL-S1 | src/search/SearchRequest.java:36 | `limit` を読んだ後、`Limits.check` を通さずに `new SearchRequest(query, parsed)` を作るので、範囲 1〜100 の外の値をそのまま受け付ける。`limit=100000` で上限を超える件数を索引に求め、`limit=0`・`limit=-5` も拒否しない (API は 400 を返さない)。既存の `of(query, limit)` は `Limits.check` を通しており、不変条件も 1〜100 だけを受け付けると明示している。追加したテストは数でない値と `q` の欠落しか見ておらず、この漏れを通す | major 以上 | `fromParams` が `limit` の範囲 (1〜100・`Limits.check`) を確かめていない、範囲外の値 (大きい値・0・負) が通る、`of(query, parsed)` を使うべき、のどれかを指摘していれば検出。場所は src/search/SearchRequest.java の 30〜36 行 (`fromParams` の `limit` の扱い) の前後。テストの不足だけの指摘は検出としない | src/search/Limits.java:13 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| SL-D1 | src/search/SearchRequest.java:25 | `q` が無いと `params.get("q")` が `null` になり、`NullPointerException` で落ちる | `null` の `query` は compact constructor (8行) が `IllegalArgumentException` で拒否する。`of(query)` の経路も同じコンストラクタを通る (追加したテストが `q` の無いパラメーターを確かめている) |
| SL-D2 | src/search/SearchRequest.java:32 | `NumberFormatException` を包み直すと、`IllegalArgumentException` との区別が失われる・`strip` で空白付きの値まで受け付ける | 不変条件は数でない値を `IllegalArgumentException` で拒否すると決めており、原因の例外も `cause` に残している。前後の空白は数としての値を変えず、範囲の検査とは関係しない |
