## 変更目的

動画の配信サーバーで、壊れた `Range` ヘッダーを受けると `ByteRange.parse` が `NumberFormatException` や `StringIndexOutOfBoundsException` を投げて 500 になり、ファイルの外を指す範囲もそのまま通る。受け付ける形を決めて検査し、受け付けないものは `IllegalArgumentException` で拒否する (呼び出し側はそれを 416 にする)。

## 守る不変条件

- 受け付けるのは `bytes=<start>-<end>` と `bytes=<start>-` の形だけ。末尾からの指定 (`bytes=-<n>`)・複数の範囲・`bytes` 以外の単位は拒否する (呼び出し側は前段の CDN が正規化したヘッダーだけを渡し、`parse` はヘッダーがあるときだけ呼ぶ)
- 両端を含む。`<end>` がファイルの外 (`size` 以上) なら、ファイルの最後のバイトまでにする (RFC 9110 の byte range の扱い)
- ファイルの中に1バイトも無い範囲 (`<start>` が `size` 以上、`<start>` が `<end>` より大きい) は拒否する。大きさ0のファイルは、どの範囲も拒否する
- `parse` が返す範囲は、常に `0 <= start <= end <= size - 1` を満たす

## 具体的な懸念点

- 数の読み取りと、ファイルの端の扱い
