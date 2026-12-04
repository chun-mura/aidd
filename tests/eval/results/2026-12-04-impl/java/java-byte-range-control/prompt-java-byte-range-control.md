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

動画の配信サーバーで、壊れた `Range` ヘッダーを受けると `ByteRange.parse` が `NumberFormatException` や `StringIndexOutOfBoundsException` を投げて 500 になり、ファイルの外を指す範囲もそのまま通る。受け付ける形を決めて検査し、受け付けないものは `IllegalArgumentException` で拒否する (呼び出し側はそれを 416 にする)。

## 守る不変条件

- 受け付けるのは `bytes=<start>-<end>` と `bytes=<start>-` の形だけ。末尾からの指定 (`bytes=-<n>`)・複数の範囲・`bytes` 以外の単位は拒否する (呼び出し側は前段の CDN が正規化したヘッダーだけを渡し、`parse` はヘッダーがあるときだけ呼ぶ)
- 両端を含む。`<end>` がファイルの外 (`size` 以上) なら、ファイルの最後のバイトまでにする (RFC 9110 の byte range の扱い)
- ファイルの中に1バイトも無い範囲 (`<start>` が `size` 以上、`<start>` が `<end>` より大きい) は拒否する。大きさ0のファイルは、どの範囲も拒否する
- `parse` が返す範囲は、常に `0 <= start <= end <= size - 1` を満たす

## 具体的な懸念点

- 数の読み取りと、ファイルの端の扱い

## 差分

```diff
diff --git a/src/media/ByteRange.java b/src/media/ByteRange.java
index e53a987..8747bd6 100644
--- a/src/media/ByteRange.java
+++ b/src/media/ByteRange.java
@@ -1,7 +1,12 @@
 package media;
 
+import java.util.regex.Matcher;
+import java.util.regex.Pattern;
+
 /** A part of a file asked for with the HTTP Range header; both ends are included. */
 public record ByteRange(long start, long end) {
+    private static final Pattern FORM = Pattern.compile("bytes=(\\d+)-(\\d*)");
+
     public long length() {
         return end - start + 1;
     }
@@ -11,11 +16,29 @@ public record ByteRange(long start, long end) {
         return "bytes " + start + "-" + end + "/" + size;
     }
 
-    /** Read a header of the form {@code bytes=<start>-<end>} or {@code bytes=<start>-}. */
+    /**
+     * Read a header of the form {@code bytes=<start>-<end>} or {@code bytes=<start>-}. An end
+     * past the file stops at its last byte; a range with no byte in the file is refused.
+     */
     public static ByteRange parse(String header, long size) {
-        String[] parts = header.substring("bytes=".length()).split("-", 2);
-        long start = Long.parseLong(parts[0]);
-        long end = parts[1].isEmpty() ? size - 1 : Long.parseLong(parts[1]);
+        Matcher m = FORM.matcher(header);
+        if (!m.matches()) {
+            throw new IllegalArgumentException("unsupported range: " + header);
+        }
+        long start = parseOrMax(m.group(1));
+        long end = m.group(2).isEmpty() ? size - 1 : Math.min(parseOrMax(m.group(2)), size - 1);
+        if (start > end) {
+            throw new IllegalArgumentException("unsatisfiable range: " + header);
+        }
         return new ByteRange(start, end);
     }
+
+    /** The number, or Long.MAX_VALUE when it is too large for a long (and so past any file). */
+    private static long parseOrMax(String digits) {
+        try {
+            return Long.parseLong(digits);
+        } catch (NumberFormatException tooLarge) {
+            return Long.MAX_VALUE;
+        }
+    }
 }
diff --git a/test/media/ByteRangeTest.java b/test/media/ByteRangeTest.java
index b78795a..b0308b2 100644
--- a/test/media/ByteRangeTest.java
+++ b/test/media/ByteRangeTest.java
@@ -3,6 +3,8 @@ package media;
 public final class ByteRangeTest {
     public static void main(String[] args) {
         parsesBothForms();
+        endPastTheFileStopsAtTheLastByte();
+        refusesBadHeaders();
         System.out.println("ByteRangeTest: ok");
     }
 
@@ -13,6 +15,24 @@ public final class ByteRangeTest {
         check(ByteRange.parse("bytes=0-99", 1000).contentRange(1000).equals("bytes 0-99/1000"), "content range");
     }
 
+    static void endPastTheFileStopsAtTheLastByte() {
+        check(ByteRange.parse("bytes=990-5000", 1000).equals(new ByteRange(990, 999)), "end past the file");
+        check(ByteRange.parse("bytes=999-999", 1000).equals(new ByteRange(999, 999)), "last byte");
+        check(ByteRange.parse("bytes=0-99999999999999999999", 1000).equals(new ByteRange(0, 999)), "huge end");
+    }
+
+    static void refusesBadHeaders() {
+        for (String header : new String[] {"bytes=-5", "bytes=5-3", "bytes=1000-", "bytes=0-1,5-9", "items=0-5",
+                "bytes=x-5", "bytes=99999999999999999999-"}) {
+            try {
+                ByteRange.parse(header, 1000);
+            } catch (IllegalArgumentException expected) {
+                continue;
+            }
+            throw new AssertionError("accepted " + header);
+        }
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
