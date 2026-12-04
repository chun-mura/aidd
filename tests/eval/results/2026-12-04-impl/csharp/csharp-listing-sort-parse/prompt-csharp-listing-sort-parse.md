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

商品一覧のページで並べ替えを選べるようにする。クエリ文字列の `sort` (`newest`・`oldest`・`cheapest`) を `ListingQuery.Order` に読む。

## 守る不変条件

- `sort` に使える値は `newest`・`oldest`・`cheapest` の3つだけ (大文字小文字と前後の空白は問わない)。それ以外の値は `ArgumentException` で拒否する (API は 400 を返す)
- `sort` が無い・空なら `newest`
- `category` の読み方は変えない

## 具体的な懸念点

- `sort` の値の検証

## 差分

```diff
diff --git a/src/Catalog/ListingQuery.cs b/src/Catalog/ListingQuery.cs
index d4e61fe..71c3c8a 100644
--- a/src/Catalog/ListingQuery.cs
+++ b/src/Catalog/ListingQuery.cs
@@ -1,3 +1,4 @@
+using System;
 using System.Collections.Generic;
 
 namespace Catalog;
@@ -5,10 +6,21 @@ namespace Catalog;
 /// <summary>The query of the listing page, read from the URL's query string.</summary>
 public sealed record ListingQuery(string? Category, SortOrder Order)
 {
-    /// <summary>Read the query. Missing parameters take their defaults.</summary>
+    /// <summary>
+    /// Read the query. Missing parameters take their defaults; a sort order the page does not
+    /// offer is refused with an ArgumentException.
+    /// </summary>
     public static ListingQuery FromParams(IReadOnlyDictionary<string, string> query)
     {
         query.TryGetValue("category", out var category);
-        return new ListingQuery(string.IsNullOrWhiteSpace(category) ? null : category.Trim(), SortOrder.Newest);
+        var order = SortOrder.Newest;
+        if (query.TryGetValue("sort", out var sort) && !string.IsNullOrWhiteSpace(sort))
+        {
+            if (!Enum.TryParse(sort.Trim(), ignoreCase: true, out order))
+            {
+                throw new ArgumentException($"unknown sort order: {sort}", nameof(query));
+            }
+        }
+        return new ListingQuery(string.IsNullOrWhiteSpace(category) ? null : category.Trim(), order);
     }
 }
diff --git a/test/Catalog/ListingQueryTest.cs b/test/Catalog/ListingQueryTest.cs
index 3ec8dc5..c564924 100644
--- a/test/Catalog/ListingQueryTest.cs
+++ b/test/Catalog/ListingQueryTest.cs
@@ -9,6 +9,8 @@ public static class ListingQueryTest
     {
         ReadsTheCategory();
         SortsByOrder();
+        ReadsTheSortOrder();
+        RefusesAnUnknownSortOrder();
         Console.WriteLine("ListingQueryTest: ok");
     }
 
@@ -33,6 +35,33 @@ public static class ListingQueryTest
         Check(Sorter.Sort(listings, SortOrder.Cheapest)[0].Title == "mug", "cheapest");
     }
 
+    static void ReadsTheSortOrder()
+    {
+        Check(Order("cheapest") == SortOrder.Cheapest, "cheapest");
+        Check(Order("Oldest") == SortOrder.Oldest, "any case");
+        Check(Order(" newest ") == SortOrder.Newest, "spaces around");
+        Check(Order("") == SortOrder.Newest, "empty means the default");
+    }
+
+    static void RefusesAnUnknownSortOrder()
+    {
+        foreach (var sort in new[] { "price", "random", "newest-first" })
+        {
+            try
+            {
+                Order(sort);
+            }
+            catch (ArgumentException)
+            {
+                continue;
+            }
+            throw new Exception("accepted the sort order " + sort);
+        }
+    }
+
+    static SortOrder Order(string sort) =>
+        ListingQuery.FromParams(new Dictionary<string, string> { ["sort"] = sort }).Order;
+
     static void Check(bool ok, string what)
     {
         if (!ok)
```
