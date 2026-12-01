## 変更目的

記事を SNS で共有するための短い path (`share_path`) を `app/slugs.py` に足す。そのために `slugify` に、slug の長さの上限 `max_length` を足す。

## 守る不変条件

- `max_length` を渡さない既存の呼び出し元 (`article_path` など) が返す slug と path は変えない。記事の path はリンクやサイトマップに保存済みで、記事はその path で引かれる
- 共有用の path は記事の ID で記事を引く。共有用の path の slug は読みやすさのためだけにある

## 具体的な懸念点

- 長いタイトルの切り方
