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

検索結果の一覧では、文書のどこに語が出てくるかが分からない。最初に一致した箇所の前後を切り出した抜粋を返す `docs::snippet` を足し、結果ごとに表示する。

## 守る不変条件

- 本文と検索語は ASCII の文字だけの文字列 (1文字は1バイト)。本文は 1MB まで
- 抜粋は、最初の一致の前 `radius` 文字・一致した語・後 `radius` 文字。本文の先頭より前・末尾より後にはみ出す分は切り詰める
- `radius` は画面の設定で 0〜200
- 一致しないとき・検索語が空のときは `std::nullopt`

## 具体的な懸念点

- 切り出す範囲の計算

## 差分

```diff
diff --git a/src/search.cpp b/src/search.cpp
index 80624a4..703a466 100644
--- a/src/search.cpp
+++ b/src/search.cpp
@@ -1,5 +1,7 @@
 #include "search.hpp"
 
+#include <algorithm>
+
 namespace docs {
 
 std::optional<std::size_t> find_term(std::string_view text, std::string_view term) {
@@ -13,4 +15,14 @@ std::optional<std::size_t> find_term(std::string_view text, std::string_view ter
     return pos;
 }
 
+std::optional<std::string> snippet(std::string_view text, std::string_view term, std::size_t radius) {
+    const auto pos = find_term(text, term);
+    if (!pos) {
+        return std::nullopt;
+    }
+    const auto begin = std::max<std::size_t>(0, *pos - radius);
+    const auto end = std::min(text.size(), *pos + term.size() + radius);
+    return std::string(text.substr(begin, end - begin));
+}
+
 }  // namespace docs
diff --git a/src/search.hpp b/src/search.hpp
index bf18bda..10abca7 100644
--- a/src/search.hpp
+++ b/src/search.hpp
@@ -2,6 +2,7 @@
 
 #include <cstddef>
 #include <optional>
+#include <string>
 #include <string_view>
 
 namespace docs {
@@ -10,4 +11,8 @@ namespace docs {
 // Returns nothing when term is empty or does not occur.
 std::optional<std::size_t> find_term(std::string_view text, std::string_view term);
 
+// The first occurrence of term with up to radius characters on each side,
+// cut at the start and the end of text. Shown under each search result.
+std::optional<std::string> snippet(std::string_view text, std::string_view term, std::size_t radius);
+
 }  // namespace docs
diff --git a/tests/search_test.cpp b/tests/search_test.cpp
index ae17f1b..92cfa2c 100644
--- a/tests/search_test.cpp
+++ b/tests/search_test.cpp
@@ -1,6 +1,7 @@
 #include "../src/search.hpp"
 
 #include <cstdio>
+#include <string_view>
 
 namespace {
 
@@ -22,6 +23,15 @@ int main() {
     check(!find_term("release notes", "Notes"), "case matters");
     check(!find_term("release notes", ""), "an empty term");
     check(!find_term("", "notes"), "an empty text");
+
+    using docs::snippet;
+    const std::string_view notes = "the release notes for version 2.4 list every fixed bug";
+    check(snippet(notes, "version", 8) == "tes for version 2.4 lis", "the text around a match");
+    check(snippet(notes, "release", 4) == "the release not", "a match near the start");
+    check(snippet(notes, "bug", 10) == "ery fixed bug", "cut at the end of the text");
+    check(snippet(notes, "notes", 0) == "notes", "no characters around");
+    check(!snippet(notes, "crash", 10), "no match");
+    check(!snippet(notes, "", 10), "an empty term");
     if (failures != 0) {
         return 1;
     }
```
