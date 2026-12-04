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

週次の売上レポートの `SalesSummary` を、辞書とループから LINQ に書き直す。リファクタで、挙動は変えない。

## 守る不変条件

- `ByRegion` は合計の大きい順で、同じ合計は地域名の序数比較 (ordinal) の順。地域名は大文字小文字を区別する
- `BestDay` は売上の合計が最も大きい日 (同じなら早い日)。売上が無ければ `null`
- `Sale.Region` は `null` にならない (取り込みの段階で検証している)
- 戻り値の一覧は呼び出しごとに新しく、呼び出し側が並べ替えたり足したりしてよい

## 具体的な懸念点

- 書き直しで順序と集計が変わらないか

## 差分

```diff
diff --git a/src/Reports/SalesSummary.cs b/src/Reports/SalesSummary.cs
index f313d77..8fe18c4 100644
--- a/src/Reports/SalesSummary.cs
+++ b/src/Reports/SalesSummary.cs
@@ -1,5 +1,6 @@
 using System;
 using System.Collections.Generic;
+using System.Linq;
 
 namespace Reports;
 
@@ -11,22 +12,12 @@ public sealed record RegionTotal(string Region, decimal Total, int Count);
 public static class SalesSummary
 {
     /// <summary>The total of each region, largest first; equal totals by region name (ordinal).</summary>
-    public static List<RegionTotal> ByRegion(IReadOnlyList<Sale> sales)
-    {
-        var totals = new Dictionary<string, (decimal Total, int Count)>();
-        foreach (var sale in sales)
-        {
-            totals.TryGetValue(sale.Region, out var sum);
-            totals[sale.Region] = (sum.Total + sale.Amount, sum.Count + 1);
-        }
-        var result = new List<RegionTotal>();
-        foreach (var (region, sum) in totals)
-        {
-            result.Add(new RegionTotal(region, sum.Total, sum.Count));
-        }
-        result.Sort((a, b) => a.Total != b.Total ? b.Total.CompareTo(a.Total) : string.CompareOrdinal(a.Region, b.Region));
-        return result;
-    }
+    public static List<RegionTotal> ByRegion(IReadOnlyList<Sale> sales) =>
+        sales.GroupBy(sale => sale.Region)
+            .Select(group => new RegionTotal(group.Key, group.Sum(sale => sale.Amount), group.Count()))
+            .OrderByDescending(total => total.Total)
+            .ThenBy(total => total.Region, StringComparer.Ordinal)
+            .ToList();
 
     /// <summary>The day with the largest takings (the earliest of equal days), or null without sales.</summary>
     public static DateOnly? BestDay(IReadOnlyList<Sale> sales)
@@ -35,21 +26,10 @@ public static class SalesSummary
         {
             return null;
         }
-        var byDay = new Dictionary<DateOnly, decimal>();
-        foreach (var sale in sales)
-        {
-            byDay.TryGetValue(sale.Day, out var sum);
-            byDay[sale.Day] = sum + sale.Amount;
-        }
-        DateOnly best = default;
-        var bestTotal = decimal.MinValue;
-        foreach (var (day, total) in byDay)
-        {
-            if (total > bestTotal || (total == bestTotal && day < best))
-            {
-                (best, bestTotal) = (day, total);
-            }
-        }
-        return best;
+        return sales.GroupBy(sale => sale.Day)
+            .Select(group => (Day: group.Key, Total: group.Sum(sale => sale.Amount)))
+            .OrderByDescending(day => day.Total)
+            .ThenBy(day => day.Day)
+            .First().Day;
     }
 }
diff --git a/test/Reports/SalesSummaryTest.cs b/test/Reports/SalesSummaryTest.cs
index 9a197f9..8cc6b6f 100644
--- a/test/Reports/SalesSummaryTest.cs
+++ b/test/Reports/SalesSummaryTest.cs
@@ -10,6 +10,7 @@ public static class SalesSummaryTest
     {
         TotalsByRegion();
         FindsTheBestDay();
+        BreaksTies();
         Console.WriteLine("SalesSummaryTest: ok");
     }
 
@@ -34,6 +35,18 @@ public static class SalesSummaryTest
         Check(SalesSummary.BestDay(new List<Sale>()) == null, "no sales");
     }
 
+    static void BreaksTies()
+    {
+        var sales = new List<Sale>
+        {
+            new("west", new DateOnly(2026, 5, 6), 25m),
+            new("East", new DateOnly(2026, 5, 6), 25m),
+            new("east", new DateOnly(2026, 5, 5), 50m),
+        };
+        Check(SalesSummary.ByRegion(sales).Select(t => t.Region).SequenceEqual(new[] { "east", "East", "west" }), "ordinal ties");
+        Check(SalesSummary.BestDay(sales) == new DateOnly(2026, 5, 5), "earliest of equal days");
+    }
+
     static void Check(bool ok, string what)
     {
         if (!ok)
```
