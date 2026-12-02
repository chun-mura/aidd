## 変更目的

商品一覧のページで並べ替えを選べるようにする。クエリ文字列の `sort` (`newest`・`oldest`・`cheapest`) を `ListingQuery.Order` に読む。

## 守る不変条件

- `sort` に使える値は `newest`・`oldest`・`cheapest` の3つだけ (大文字小文字と前後の空白は問わない)。それ以外の値は `ArgumentException` で拒否する (API は 400 を返す)
- `sort` が無い・空なら `newest`
- `category` の読み方は変えない

## 具体的な懸念点

- `sort` の値の検証
