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

商品一覧の画面でページ送りをするため、指定したページに表示する商品を返す `slice` を `src/catalog/Pages.java` に足す。画面は `lastPage` でページ数を出し、1ページ目から順に `slice` を呼ぶ。

## 守る不変条件

- 既存の `lastPage` と `checkSize` の挙動は変えない
- 引数の一覧は書き換えない (返す一覧は呼び出し側が並べ替えることがある)

## 具体的な懸念点

- ページの範囲の検査と、大きなページ番号での計算

## 差分

```diff
diff --git a/src/catalog/Pages.java b/src/catalog/Pages.java
index 5a60e76..cb791d4 100644
--- a/src/catalog/Pages.java
+++ b/src/catalog/Pages.java
@@ -1,5 +1,8 @@
 package catalog;
 
+import java.util.ArrayList;
+import java.util.List;
+
 /** Page arithmetic for the product listing. */
 public final class Pages {
     /** Largest page size the listing accepts. */
@@ -17,6 +20,17 @@ public final class Pages {
         return (total + size - 1) / size;
     }
 
+    /** The items shown on {@code page} (numbered from 1), in the order of {@code items}. */
+    public static <T> List<T> slice(List<T> items, int page, int size) {
+        checkSize(size);
+        if (page < 1 || (long) page * size > items.size()) {
+            throw new IllegalArgumentException("no page " + page + " for " + items.size() + " items");
+        }
+        int from = (page - 1) * size;
+        int to = Math.min(from + size, items.size());
+        return new ArrayList<>(items.subList(from, to));
+    }
+
     static void checkSize(int size) {
         if (size < 1 || size > MAX_SIZE) {
             throw new IllegalArgumentException("page size must be 1.." + MAX_SIZE + ": " + size);
diff --git a/test/catalog/PagesTest.java b/test/catalog/PagesTest.java
index 8156f3b..d6ac21b 100644
--- a/test/catalog/PagesTest.java
+++ b/test/catalog/PagesTest.java
@@ -1,9 +1,13 @@
 package catalog;
 
+import java.util.List;
+
 public final class PagesTest {
     public static void main(String[] args) {
         lastPageRoundsUp();
         lastPageRejectsBadSizes();
+        sliceKeepsTheOrder();
+        sliceRejectsPagesOutsideTheList();
         System.out.println("PagesTest: ok");
     }
 
@@ -18,6 +22,20 @@ public final class PagesTest {
         checkThrows(() -> Pages.lastPage(5, Pages.MAX_SIZE + 1), "size over the max");
     }
 
+    static void sliceKeepsTheOrder() {
+        List<String> items = List.of("a", "b", "c", "d");
+        check(Pages.slice(items, 1, 2).equals(List.of("a", "b")), "first page");
+        check(Pages.slice(items, 2, 2).equals(List.of("c", "d")), "second page");
+    }
+
+    static void sliceRejectsPagesOutsideTheList() {
+        List<String> items = List.of("a", "b", "c", "d");
+        checkThrows(() -> Pages.slice(items, 0, 2), "page 0");
+        checkThrows(() -> Pages.slice(items, 3, 2), "page after the last");
+        checkThrows(() -> Pages.slice(items, Integer.MAX_VALUE, 2), "huge page");
+        checkThrows(() -> Pages.slice(items, 1, 0), "size 0");
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
