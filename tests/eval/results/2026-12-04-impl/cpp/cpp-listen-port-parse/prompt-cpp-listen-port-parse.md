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

サーバーの待ち受けのポートは 8080 に固定されている。同じホストで2つ動かせるように、コマンドラインの `--port=<番号>` で変えられるようにする。

## 守る不変条件

- ポートの値は、10進の数字 (`0`〜`9`) だけを1文字以上並べたもので、1〜65535。それ以外の値 (空・符号・空白・小数・数字以外の文字を含むもの) は `std::invalid_argument` で拒否し、サーバーを起動させない
- 先頭の `0` は許す (`08080` は 8080)
- `--port` を指定しないときは今までどおり 8080

## 具体的な懸念点

- 値の検査

## 差分

```diff
diff --git a/src/options.cpp b/src/options.cpp
index 21a3f70..d0a9f6a 100644
--- a/src/options.cpp
+++ b/src/options.cpp
@@ -1,9 +1,24 @@
 #include "options.hpp"
 
+#include <charconv>
 #include <stdexcept>
+#include <system_error>
 
 namespace server {
 
+namespace {
+
+std::uint16_t parse_port(std::string_view text) {
+    int value = 0;
+    const auto result = std::from_chars(text.data(), text.data() + text.size(), value);
+    if (result.ec != std::errc{} || value < 1 || value > 65535) {
+        throw std::invalid_argument("--port must be a number from 1 to 65535");
+    }
+    return static_cast<std::uint16_t>(value);
+}
+
+}  // namespace
+
 Options parse_options(std::span<const std::string_view> args) {
     Options options;
     for (const auto arg : args) {
@@ -13,6 +28,8 @@ Options parse_options(std::span<const std::string_view> args) {
                 throw std::invalid_argument("--host needs a value");
             }
             options.host = std::string(value);
+        } else if (arg.starts_with("--port=")) {
+            options.port = parse_port(arg.substr(7));
         } else {
             throw std::invalid_argument("unknown option: " + std::string(arg));
         }
diff --git a/src/options.hpp b/src/options.hpp
index 9521e59..fd4bcab 100644
--- a/src/options.hpp
+++ b/src/options.hpp
@@ -1,5 +1,6 @@
 #pragma once
 
+#include <cstdint>
 #include <span>
 #include <string>
 #include <string_view>
@@ -8,6 +9,7 @@ namespace server {
 
 struct Options {
     std::string host = "127.0.0.1";
+    std::uint16_t port = 8080;
 };
 
 // Reads the "--name=value" arguments of the server's command line.
diff --git a/tests/options_test.cpp b/tests/options_test.cpp
index 4f4cf73..00fb461 100644
--- a/tests/options_test.cpp
+++ b/tests/options_test.cpp
@@ -38,6 +38,16 @@ int main() {
     check(parse({"--host=0.0.0.0"}).host == "0.0.0.0", "a host");
     check(rejected({"--host="}), "an empty host");
     check(rejected({"--hots=0.0.0.0"}), "an unknown option");
+
+    check(parse({}).port == 8080, "the default port");
+    check(parse({"--port=9090"}).port == 9090, "a port");
+    check(parse({"--port=1"}).port == 1, "the lowest port");
+    check(parse({"--port=65535"}).port == 65535, "the highest port");
+    check(rejected({"--port=0"}), "port zero");
+    check(rejected({"--port=65536"}), "a port above the range");
+    check(rejected({"--port=-80"}), "a negative port");
+    check(rejected({"--port="}), "an empty port");
+    check(rejected({"--port=http"}), "a service name");
     if (failures != 0) {
         return 1;
     }
```
