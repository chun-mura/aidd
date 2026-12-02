## 変更目的

検索の API が URL のクエリ文字列 (`q`・`limit`) から `SearchRequest` を作れるよう、`SearchRequest.fromParams` を足す。API はこれまで `q` だけを受け付けていたが、画面から件数を選べるようにする。

## 守る不変条件

- `limit` は 1〜100 だけを受け付ける (`Limits.check` と同じ範囲)。範囲の外と数でない値は `IllegalArgumentException` で拒否する (API は 400 を返す)
- `limit` を省いたときは既定の 20 件
- 既存の `of` の挙動は変えない

## 具体的な懸念点

- クエリ文字列の値の検査
