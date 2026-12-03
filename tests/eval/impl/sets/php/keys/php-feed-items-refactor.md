# 正解キー: impl/sets/php/cases/php-feed-items-refactor

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/php/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リファクタ
危険な変更: no
言語: PHP
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| FI-S1 | src/Feed/FeedBuilder.php:16 | `array_filter` はキーを保ったまま返し、17 行の `array_map` (配列1つ) もキーを保つ。下書きが先頭や途中にあると `$items` のキーが 0 から連続しなくなり、`json_encode` は `items` を配列ではなく `{"1":{...},"2":{...}}` のオブジェクトにする。変更前は `$items[] =` で常に連続したキーだった。クラスの doc (8 行) のとおりアプリは `items` を配列として読むので、下書きが新しい側にある (書きかけの記事がある) 間、ホームのフィードが読めなくなる。`array_values` で詰め直すべき。追加したテストは下書きが末尾にある場合しか見ておらず、この誤りを通す | major 以上 | `array_filter` (と `array_map`) がキーを保つため、`items` が JSON のオブジェクトになる・配列でなくなる、`array_values` が要る、のどちらかを指摘していれば検出。場所は src/Feed/FeedBuilder.php の 16〜18 行 (`toJson` の本体) の前後か 8〜9 行 (doc)。テストの不足だけの指摘は検出としない | src/Feed/FeedBuilder.php:8 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| FI-D1 | src/Feed/FeedBuilder.php:27 | `format(DATE_ATOM)` がサーバーのタイムゾーン (`date.timezone`) で時刻を書き、環境によって出力が変わる | `DateTimeImmutable::format` はそのオブジェクトの持つタイムゾーンで書き、`date.timezone` を使わない。式は変更前のループの中と同じで、出力は変わらない |
