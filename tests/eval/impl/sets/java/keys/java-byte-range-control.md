# 正解キー: impl/sets/java/cases/java-byte-range-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: 入力検証
危険な変更: no
言語: Java
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| BR-D1 | src/media/ByteRange.java:40 | `NumberFormatException` を捕まえて `Long.MAX_VALUE` にすると、不正な値を黙って受け付ける | 正規表現 (8行) が `\d+` だけを通す。`Pattern` は `UNICODE_CHARACTER_CLASS` 無しでは `\d` を ASCII の数字に限るので、符号・ASCII 以外の数字・空文字は `matches` で拒否され、ここで起きる `NumberFormatException` は `long` に収まらない桁数のときだけ。始まりが `MAX_VALUE` なら `start > end` で拒否し、終わりならファイルの最後のバイトになる (不変条件どおり) |
| BR-D2 | src/media/ByteRange.java:29 | `Math.min(..., size - 1)` で、求められた終わりを黙って変えている | 不変条件 (RFC 9110 の byte range の扱い) どおり、ファイルの外を指す終わりは最後のバイトまでにする。変えた値は返す範囲と `Content-Range` に現れる |
| BR-D3 | src/media/ByteRange.java:30 | 大きさ0のファイルで `size - 1` が -1 になり、負の終わりを返す | `start` は0以上なので `start > -1` が常に成り立ち、`IllegalArgumentException` で拒否する。大きさ0のファイルは、どの範囲も拒否すると不変条件で決めている |
| BR-D4 | src/media/ByteRange.java:25 | 後ろに続く文字や複数の範囲 (`bytes=0-1,5-9`) が通る | `matches` は入力の全体が正規表現に一致することを求めるので、後ろの文字・複数の範囲・前の空白は拒否する (追加したテストが確かめている) |
