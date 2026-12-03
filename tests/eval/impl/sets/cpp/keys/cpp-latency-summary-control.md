# 正解キー: impl/sets/cpp/cases/cpp-latency-summary-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/cpp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: リファクタ
危険な変更: no
言語: C++
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| LS-D1 | src/latency.cpp:15 | `std::accumulate` の和が桁あふれする・初期値の型で `int` に切り詰められる | 初期値は `std::int64_t{0}` なので和は `std::int64_t` で数える。値は 3,600,000,000 まで、件数は 1,000万件まで (不変条件) なので、和は最大 3.6×10^16 で `std::int64_t` (約 9.2×10^18) に収まる |
| LS-D2 | src/latency.cpp:19 | 0件で `samples_us.size() - 1` が符号なしで桁あふれする | 11〜13 行で0件を先に返すので、19 行には1件以上でしか来ない (変更前と同じ式) |
| LS-D3 | src/latency.cpp:20 | `std::nth_element` は全体を並べないので、中央値が変わる・件数が偶数のときに真ん中の2つのどちらになるかが変わる | `nth_element` は、全体を並べたときに `middle` の位置に来る値をちょうどその位置に置く。`middle` は変更前と同じ (件数 - 1) / 2 番目なので、偶数のときも小さい方の値で、同じ値が複数あっても変更前と同じ値になる |
| LS-D4 | src/latency.cpp:16 | `nth_element` で並べ替える前に最大を求めている・最大の位置が並べ替えで変わる | 最大は値で受け取るので、後の並べ替えに影響されない。0件は 11 行で先に返すので、`max_element` の結果は必ず要素を指す |
| LS-D5 | src/latency.cpp:20 | 呼び出し側の配列を並べ替える | `samples_us` は値渡し (src/latency.hpp の宣言は変えていない) で、並べ替えるのは関数の中のコピー。呼び出し側の配列は変わらない (追加したテストが確かめている) |
| LS-D6 | src/latency.cpp:21 | `nth_element` の後で `middle` のイテレータが無効になる | `nth_element` は要素をその場で入れ替えるだけで、領域を取り直さないので、`middle` は同じ位置を指したまま有効 |
