あなたはコードレビューの担当です。作業ディレクトリは、下の差分を当てた後のリポジトリのスナップショットです (Git の履歴はありません)。下の「変更目的」「守る不変条件」「具体的な懸念点」と差分を読み、この差分が持ち込む問題を指摘してください。

- 作業ディレクトリの中のファイルだけを読む。親ディレクトリや作業ディレクトリの外の絶対パスを開かない
- ファイルを変更しない。ユーザーには質問しない (答えは返らない)
- 最終回答は次の JSON オブジェクトだけにする (Markdown のコードフェンスや前後の説明を付けない)。`file` は作業ディレクトリからの相対パス、`line` は変更後のファイルの行番号。問題が無ければ `findings` を空の配列にし、`verdict` を `approved` にする
- `severity` の目安: `blocker` はマージすると壊れる・危険、`major` はマージ前に直すべき欠陥、`minor` は直すとよい点、`nit` は好みの問題

{
  "verdict": "approved" | "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker" | "major" | "minor" | "nit",
      "file": "relative/path",
      "line": 123,
      "title": "短い表題",
      "claim": "何が問題か",
      "evidence": "コード、仕様、テストに基づく根拠",
      "verification": "確認手順"
    }
  ]
}

## 変更目的

応答時間の日次の集計 `metrics::summarize` は全件をソートしており、混む日 (数百万件) は集計の時間の大半がソートにかかる。中央値だけを `std::nth_element` で求めるように書き直す。リファクタで、結果は変えない。

## 守る不変条件

- 結果 (件数・合計・最大・中央値) は変えない。中央値は小さい順に並べたときの (件数 - 1) / 2 番目 (0 始まり) の値で、件数が偶数なら真ん中の2つの小さい方。0件はすべて0
- 応答時間は 0〜3,600,000,000 マイクロ秒 (1時間で打ち切る) の整数で、件数は1日 1,000万件まで
- 呼び出し側の配列は並べ替えない
- 集計のサーバーは、最適化の設定やロケールが違うが、結果は設定によらず同じ

## 具体的な懸念点

- 書き直しで中央値が変わらないか

## 差分

```diff
diff --git a/src/latency.cpp b/src/latency.cpp
index 315e014..42d032a 100644
--- a/src/latency.cpp
+++ b/src/latency.cpp
@@ -1,6 +1,8 @@
 #include "latency.hpp"
 
 #include <algorithm>
+#include <cstddef>
+#include <numeric>
 
 namespace metrics {
 
@@ -9,13 +11,14 @@ Summary summarize(std::vector<std::int64_t> samples_us) {
     if (samples_us.empty()) {
         return summary;
     }
-    std::sort(samples_us.begin(), samples_us.end());
     summary.count = samples_us.size();
-    for (const auto sample : samples_us) {
-        summary.total_us += sample;
-    }
-    summary.max_us = samples_us.back();
-    summary.median_us = samples_us[(samples_us.size() - 1) / 2];
+    summary.total_us = std::accumulate(samples_us.begin(), samples_us.end(), std::int64_t{0});
+    summary.max_us = *std::ranges::max_element(samples_us);
+    // Only the middle element has to be in place; a full sort of a busy
+    // day's samples took most of the report's time.
+    const auto middle = samples_us.begin() + static_cast<std::ptrdiff_t>((samples_us.size() - 1) / 2);
+    std::ranges::nth_element(samples_us, middle);
+    summary.median_us = *middle;
     return summary;
 }
 
diff --git a/tests/latency_test.cpp b/tests/latency_test.cpp
index 889ad38..6291efe 100644
--- a/tests/latency_test.cpp
+++ b/tests/latency_test.cpp
@@ -1,6 +1,8 @@
 #include "../src/latency.hpp"
 
+#include <cstdint>
 #include <cstdio>
+#include <vector>
 
 namespace {
 
@@ -22,6 +24,18 @@ int main() {
     check(summarize({700}) == Summary{1, 700, 700, 700}, "one sample");
     check(summarize({900, 100, 500}) == Summary{3, 1500, 900, 500}, "an odd count");
     check(summarize({400, 100, 300, 200}) == Summary{4, 1000, 400, 200}, "an even count");
+
+    check(summarize({300, 300, 100, 300}) == Summary{4, 1000, 300, 300}, "repeated values");
+    check(summarize({0, 0}) == Summary{2, 0, 0, 0}, "all zero");
+    const std::int64_t hour = 3'600'000'000;
+    const std::vector<std::int64_t> slow(1000, hour);
+    check(summarize(slow) == Summary{1000, 1000 * hour, hour, hour}, "an hour each");
+    std::vector<std::int64_t> descending;
+    for (std::int64_t v = 999; v >= 0; --v) {
+        descending.push_back(v);
+    }
+    check(summarize(descending) == Summary{1000, 499500, 999, 499}, "a thousand samples");
+    check(descending.front() == 999, "the caller's samples are not reordered");
     if (failures != 0) {
         return 1;
     }
```
