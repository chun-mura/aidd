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

これまで操作の記録は夜間の一括処理で `writeAll` が書き出していた。API サーバーが要求を処理するたびに、その要求の記録を同じファイルの末尾に足せるよう、`Exporter.append` を足す。API サーバーは数週間止めずに動き、要求ごとに `append` を呼ぶ。ファイルへの追記は、要求を順に処理する1つの書き出し用のスレッドだけが行う。書き出しのループは `writeAll` と共通にする。

## 守る不変条件

- `writeAll` の出力 (行の形と、古いファイルを置き換えること) は変えない
- `append` は既存の行を残し、ファイルが無ければ作る

## 具体的な懸念点

- 追記のときのファイルの開き方

## 差分

```diff
diff --git a/src/export/Exporter.java b/src/export/Exporter.java
index 5661a14..600c79c 100644
--- a/src/export/Exporter.java
+++ b/src/export/Exporter.java
@@ -4,6 +4,7 @@ import java.io.BufferedWriter;
 import java.io.IOException;
 import java.nio.file.Files;
 import java.nio.file.Path;
+import java.nio.file.StandardOpenOption;
 import java.util.List;
 
 /** Writes the activity export that the audit job collects every night. */
@@ -14,10 +15,21 @@ public final class Exporter {
     /** Write all rows to a new file, replacing an older one. */
     public static void writeAll(Path out, List<Row> rows) throws IOException {
         try (BufferedWriter w = Files.newBufferedWriter(out)) {
-            for (Row row : rows) {
-                w.write(row.toCsv());
-                w.newLine();
-            }
+            writeRows(w, rows);
+        }
+    }
+
+    /** Add the rows at the end of the file, creating the file when it does not exist yet. */
+    public static void append(Path out, List<Row> rows) throws IOException {
+        BufferedWriter w = Files.newBufferedWriter(out, StandardOpenOption.CREATE, StandardOpenOption.APPEND);
+        writeRows(w, rows);
+        w.close();
+    }
+
+    private static void writeRows(BufferedWriter w, List<Row> rows) throws IOException {
+        for (Row row : rows) {
+            w.write(row.toCsv());
+            w.newLine();
         }
     }
 }
diff --git a/test/export/ExporterTest.java b/test/export/ExporterTest.java
index ec73514..f7ad6b8 100644
--- a/test/export/ExporterTest.java
+++ b/test/export/ExporterTest.java
@@ -8,6 +8,8 @@ public final class ExporterTest {
     public static void main(String[] args) throws Exception {
         Path dir = Files.createTempDirectory("export-test");
         writeAllReplacesTheFile(dir);
+        appendKeepsTheEarlierRows(dir);
+        appendCreatesTheFile(dir);
         System.out.println("ExporterTest: ok");
     }
 
@@ -18,6 +20,19 @@ public final class ExporterTest {
         check(Files.readAllLines(out).equals(List.of("bob,logout,2")), "only the last rows");
     }
 
+    static void appendKeepsTheEarlierRows(Path dir) throws Exception {
+        Path out = dir.resolve("log.csv");
+        Exporter.writeAll(out, List.of(new Row("ann", "login", 1L)));
+        Exporter.append(out, List.of(new Row("bob", "logout", 2L), new Row("cid", "login", 3L)));
+        check(Files.readAllLines(out).equals(List.of("ann,login,1", "bob,logout,2", "cid,login,3")), "rows added at the end");
+    }
+
+    static void appendCreatesTheFile(Path dir) throws Exception {
+        Path out = dir.resolve("new.csv");
+        Exporter.append(out, List.of(new Row("ann", "login", 1L)));
+        check(Files.readAllLines(out).equals(List.of("ann,login,1")), "new file");
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
