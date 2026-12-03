# 正解キー: impl/sets/php/cases/php-bill-split-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/php/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: リファクタ
危険な変更: no
言語: PHP
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| SB-D1 | src/Bills/BillSplitter.php:22 | 負の請求額で `%` が負の余りを返し、配り方が壊れる | 18 行の検査 (変更していない) が負の請求額と0人以下を先に拒否するので、`intdiv` と `%` は 0 以上の値と1以上の人数でしか呼ばれない |
| SB-D2 | src/Bills/BillSplitter.php:21 | 大きな請求額の割り算が浮動小数点になり、`precision` の設定や丸めで1セントずれる | `/` を使わず `intdiv` と `%` で整数のまま計算するので、浮動小数点を通らず、`precision` などの設定にもよらない。各人の額も整数で、合計は請求額と一致する |
| SB-D3 | src/Bills/BillSplitter.php:25 | 余りを配る相手や順が変更前のループと変わる | 変更前のループは先頭から1セントずつ順に配るので、余り `$leftOver` 人の先頭の人が1セント多くなる。`$i < $leftOver` も同じ人に同じ額を配る (変更前のテストがそのまま通る) |
