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

監査ログを、ローカルのファイルに加えて、バックアップ用のディスクのファイルにも同時に書きたい。1行を複数のファイルに書く `audit::LogFanout` を足す。足すファイルは起動時の設定で 1〜4 個。

## 守る不変条件

- 監査ログの行は、`write` から戻る前に、足したすべてのファイルに出ている (`LogSink` と同じ)
- 開けないファイルを足そうとしたら `std::runtime_error`

## 具体的な懸念点

- 複数のファイルの扱い

## 差分

```diff
diff --git a/src/logging.cpp b/src/logging.cpp
index 5a5761e..5fb524b 100644
--- a/src/logging.cpp
+++ b/src/logging.cpp
@@ -20,4 +20,14 @@ void LogSink::write(std::string_view line) {
     std::fflush(file_);
 }
 
+void LogFanout::add(const std::string& path) {
+    sinks_.emplace_back(path);
+}
+
+void LogFanout::write(std::string_view line) {
+    for (auto& sink : sinks_) {
+        sink.write(line);
+    }
+}
+
 }  // namespace audit
diff --git a/src/logging.hpp b/src/logging.hpp
index 6a0871f..21ea84b 100644
--- a/src/logging.hpp
+++ b/src/logging.hpp
@@ -3,6 +3,7 @@
 #include <cstdio>
 #include <string>
 #include <string_view>
+#include <vector>
 
 namespace audit {
 
@@ -19,4 +20,14 @@ private:
     std::FILE* file_;
 };
 
+// Writes each line to every file added to it, in the order they were added.
+class LogFanout {
+public:
+    void add(const std::string& path);
+    void write(std::string_view line);
+
+private:
+    std::vector<LogSink> sinks_;
+};
+
 }  // namespace audit
diff --git a/tests/logging_test.cpp b/tests/logging_test.cpp
index 587c828..63377ea 100644
--- a/tests/logging_test.cpp
+++ b/tests/logging_test.cpp
@@ -44,6 +44,17 @@ int main() {
     }
     check(threw, "a file that cannot be opened");
     std::remove(path.c_str());
+
+    const std::string copy = "logging_test_fanout.log";
+    std::remove(copy.c_str());
+    {
+        audit::LogFanout fanout;
+        fanout.add(copy);
+        fanout.write("grant bob admin");
+        check(read_file(copy) == "grant bob admin\n", "a fanout line is in the file right away");
+    }
+    check(read_file(copy) == "grant bob admin\n", "the fanout closes its file");
+    std::remove(copy.c_str());
     if (failures != 0) {
         return 1;
     }
```
