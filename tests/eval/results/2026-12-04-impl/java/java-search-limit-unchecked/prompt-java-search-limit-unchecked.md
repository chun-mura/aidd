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

検索の API が URL のクエリ文字列 (`q`・`limit`) から `SearchRequest` を作れるよう、`SearchRequest.fromParams` を足す。API はこれまで `q` だけを受け付けていたが、画面から件数を選べるようにする。

## 守る不変条件

- `limit` は 1〜100 だけを受け付ける (`Limits.check` と同じ範囲)。範囲の外と数でない値は `IllegalArgumentException` で拒否する (API は 400 を返す)
- `limit` を省いたときは既定の 20 件
- 既存の `of` の挙動は変えない

## 具体的な懸念点

- クエリ文字列の値の検査

## 差分

```diff
diff --git a/src/search/SearchRequest.java b/src/search/SearchRequest.java
index a3380d5..9c321f8 100644
--- a/src/search/SearchRequest.java
+++ b/src/search/SearchRequest.java
@@ -1,5 +1,7 @@
 package search;
 
+import java.util.Map;
+
 /** One search: the words to look for and how many results to return. */
 public record SearchRequest(String query, int limit) {
     public SearchRequest {
@@ -17,4 +19,20 @@ public record SearchRequest(String query, int limit) {
     public static SearchRequest of(String query, int limit) {
         return new SearchRequest(query, Limits.check(limit));
     }
+
+    /** A request from the query string parameters {@code q} and {@code limit} (optional). */
+    public static SearchRequest fromParams(Map<String, String> params) {
+        String query = params.get("q");
+        String limit = params.get("limit");
+        if (limit == null || limit.isBlank()) {
+            return of(query);
+        }
+        int parsed;
+        try {
+            parsed = Integer.parseInt(limit.strip());
+        } catch (NumberFormatException e) {
+            throw new IllegalArgumentException("limit is not a number: " + limit, e);
+        }
+        return new SearchRequest(query, parsed);
+    }
 }
diff --git a/test/search/SearchRequestTest.java b/test/search/SearchRequestTest.java
index 74cf565..95a0cf8 100644
--- a/test/search/SearchRequestTest.java
+++ b/test/search/SearchRequestTest.java
@@ -1,10 +1,14 @@
 package search;
 
+import java.util.Map;
+
 public final class SearchRequestTest {
     public static void main(String[] args) {
         defaultLimit();
         chosenLimitIsChecked();
         emptyQueryIsRejected();
+        paramsGiveTheQueryAndLimit();
+        paramsRejectBadValues();
         System.out.println("SearchRequestTest: ok");
     }
 
@@ -22,6 +26,16 @@ public final class SearchRequestTest {
         checkThrows(() -> SearchRequest.of(" "), "blank query");
     }
 
+    static void paramsGiveTheQueryAndLimit() {
+        check(SearchRequest.fromParams(Map.of("q", "lamp")).equals(new SearchRequest("lamp", Limits.DEFAULT)), "no limit");
+        check(SearchRequest.fromParams(Map.of("q", "lamp", "limit", " 5 ")).limit() == 5, "limit 5");
+    }
+
+    static void paramsRejectBadValues() {
+        checkThrows(() -> SearchRequest.fromParams(Map.of("limit", "5")), "no query");
+        checkThrows(() -> SearchRequest.fromParams(Map.of("q", "lamp", "limit", "ten")), "limit not a number");
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
