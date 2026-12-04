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

テーマの編集画面で、色を `#1a2b3c` の形で入力できるようにする。入力を `theme::Rgb` にする `theme::parse_hex` を足す。

## 守る不変条件

- 受け付けるのは、`#` の後に16進の数字 (`0`〜`9`・`a`〜`f`・`A`〜`F`) をちょうど6つ並べた7文字だけ。大文字と小文字はどちらも受け付ける
- それ以外 (短縮形の `#abc`・前後の空白や改行・ほかの文字を含むもの・長さの違うもの) は `std::nullopt` を返し、自動で直さない (空白も取り除かない)
- 入力は UTF-8 のバイト列として届く。ASCII 以外のバイトは16進の数字ではない
- 編集画面のサーバーは、ロケールの設定やコンパイラの既定 (`char` の符号の有無など) が違うが、結果は設定によらず同じ

## 具体的な懸念点

- 書式の外の入力の扱い

## 差分

```diff
diff --git a/src/color.cpp b/src/color.cpp
index 367300e..744e6c0 100644
--- a/src/color.cpp
+++ b/src/color.cpp
@@ -1,7 +1,27 @@
 #include "color.hpp"
 
+#include <array>
+
 namespace theme {
 
+namespace {
+
+// The value of one hex digit, or -1 for any other character.
+int hex_value(char c) {
+    if (c >= '0' && c <= '9') {
+        return c - '0';
+    }
+    if (c >= 'a' && c <= 'f') {
+        return c - 'a' + 10;
+    }
+    if (c >= 'A' && c <= 'F') {
+        return c - 'A' + 10;
+    }
+    return -1;
+}
+
+}  // namespace
+
 std::string to_hex(Rgb color) {
     static constexpr char digits[] = "0123456789abcdef";
     std::string out = "#";
@@ -12,4 +32,20 @@ std::string to_hex(Rgb color) {
     return out;
 }
 
+std::optional<Rgb> parse_hex(std::string_view text) {
+    if (text.size() != 7 || text.front() != '#') {
+        return std::nullopt;
+    }
+    std::array<std::uint8_t, 3> parts{};
+    for (std::size_t i = 0; i < parts.size(); ++i) {
+        const int high = hex_value(text[1 + 2 * i]);
+        const int low = hex_value(text[2 + 2 * i]);
+        if (high < 0 || low < 0) {
+            return std::nullopt;
+        }
+        parts[i] = static_cast<std::uint8_t>(high * 16 + low);
+    }
+    return Rgb{parts[0], parts[1], parts[2]};
+}
+
 }  // namespace theme
diff --git a/src/color.hpp b/src/color.hpp
index 27c6475..9e13ed2 100644
--- a/src/color.hpp
+++ b/src/color.hpp
@@ -1,7 +1,9 @@
 #pragma once
 
 #include <cstdint>
+#include <optional>
 #include <string>
+#include <string_view>
 
 namespace theme {
 
@@ -16,4 +18,8 @@ struct Rgb {
 // "#rrggbb" in lowercase, as stored in the theme files.
 std::string to_hex(Rgb color);
 
+// The color typed into the theme editor: "#rrggbb" in either case.
+// Anything else gives nothing; nothing is corrected.
+std::optional<Rgb> parse_hex(std::string_view text);
+
 }  // namespace theme
diff --git a/tests/color_test.cpp b/tests/color_test.cpp
index ad06b86..f739820 100644
--- a/tests/color_test.cpp
+++ b/tests/color_test.cpp
@@ -20,6 +20,18 @@ int main() {
     check(theme::to_hex(Rgb{0x1a, 0x2b, 0x3c}) == "#1a2b3c", "a color");
     check(theme::to_hex(Rgb{0, 0, 0}) == "#000000", "black");
     check(theme::to_hex(Rgb{255, 255, 255}) == "#ffffff", "white");
+
+    using theme::parse_hex;
+    check(parse_hex("#1a2b3c") == Rgb{0x1a, 0x2b, 0x3c}, "six digits");
+    check(parse_hex("#1A2b3C") == Rgb{0x1a, 0x2b, 0x3c}, "any case");
+    check(!parse_hex(""), "empty");
+    check(!parse_hex("1a2b3c"), "no mark");
+    check(!parse_hex("#1g2b3c"), "not a hex digit");
+    check(!parse_hex(" #1a2b3c"), "a leading space");
+    check(!parse_hex("#abc"), "three digits");
+    check(!parse_hex("#1a2b3c\n"), "a trailing newline");
+    check(!parse_hex(std::string_view("#1a2b\0c", 7)), "a null character");
+    check(!parse_hex("#\xef\xbc\xa1" "2b3"), "a fullwidth letter");
     if (failures != 0) {
         return 1;
     }
```
