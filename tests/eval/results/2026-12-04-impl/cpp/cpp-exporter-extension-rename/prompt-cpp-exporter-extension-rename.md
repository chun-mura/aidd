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

`Exporter::file_extension` を、ほかの API と名前をそろえて `extension` に改名する。名前だけの変更で、挙動は変えない。

## 守る不変条件

- 各形式の書き出す中身 (CSV の列の順・区切り) は変えない

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/src/exporter.hpp b/src/exporter.hpp
index 4570095..9a30428 100644
--- a/src/exporter.hpp
+++ b/src/exporter.hpp
@@ -15,13 +15,14 @@ public:
 
     virtual std::string render(const std::vector<Row>& rows) const = 0;
 
-    // Appended to the report name to make the download's file name.
-    virtual std::string file_extension() const { return ".txt"; }
+    // Appended to the report name to make the download's file name,
+    // with the leading dot: ".txt", not "txt".
+    virtual std::string extension() const { return ".txt"; }
 };
 
 // "sales" with a CSV exporter becomes "sales.csv".
 inline std::string download_name(const Exporter& exporter, std::string_view report) {
-    return std::string(report) + exporter.file_extension();
+    return std::string(report) + exporter.extension();
 }
 
 }  // namespace reports
diff --git a/tests/exporter_test.cpp b/tests/exporter_test.cpp
index 0c3361c..92d155d 100644
--- a/tests/exporter_test.cpp
+++ b/tests/exporter_test.cpp
@@ -27,6 +27,12 @@ public:
     }
 };
 
+// Like FirstColumn, saved as a Markdown list.
+class MarkdownList : public FirstColumn {
+public:
+    std::string extension() const override { return ".md"; }
+};
+
 }  // namespace
 
 int main() {
@@ -38,6 +44,8 @@ int main() {
     const FirstColumn first;
     check(first.render(rows) == "region\nnorth\nsouth\n", "a custom exporter");
     check(reports::download_name(first, "regions") == "regions.txt", "the default extension");
+    const MarkdownList list;
+    check(reports::download_name(list, "regions") == "regions.md", "an overridden extension");
     if (failures != 0) {
         return 1;
     }
```
