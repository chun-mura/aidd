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

`Ledger` の検索と集計を、ループから LINQ に書き直す。リファクタで、挙動は変えない。

## 守る不変条件

- `Overdue` は、期日を過ぎていて督促していない請求書を、発行の順に返す
- `Get` は、無い番号には `KeyNotFoundException` を投げる

## 具体的な懸念点

- 書き直しで結果が変わらないか

## 差分

```diff
diff --git a/src/Billing/Ledger.cs b/src/Billing/Ledger.cs
index 91edfc7..e226dd5 100644
--- a/src/Billing/Ledger.cs
+++ b/src/Billing/Ledger.cs
@@ -1,5 +1,6 @@
 using System;
 using System.Collections.Generic;
+using System.Linq;
 
 namespace Billing;
 
@@ -12,41 +13,15 @@ public sealed class Ledger
 
     public void Add(Invoice invoice) => _invoices.Add(invoice);
 
-    public Invoice Get(string number)
-    {
-        foreach (var invoice in _invoices)
-        {
-            if (invoice.Number == number)
-            {
-                return invoice;
-            }
-        }
-        throw new KeyNotFoundException($"no invoice {number}");
-    }
+    public Invoice Get(string number) =>
+        _invoices.FirstOrDefault(i => i.Number == number)
+        ?? throw new KeyNotFoundException($"no invoice {number}");
 
-    public decimal OpenTotal()
-    {
-        var total = 0m;
-        foreach (var invoice in _invoices)
-        {
-            total += invoice.Amount;
-        }
-        return total;
-    }
+    public decimal OpenTotal() => _invoices.Sum(i => i.Amount);
 
     /// <summary>The invoices past their due date that were not reminded yet, in issue order.</summary>
-    public IEnumerable<Invoice> Overdue(DateOnly today)
-    {
-        var overdue = new List<Invoice>();
-        foreach (var invoice in _invoices)
-        {
-            if (invoice.Due < today && !invoice.Reminded)
-            {
-                overdue.Add(invoice);
-            }
-        }
-        return overdue;
-    }
+    public IEnumerable<Invoice> Overdue(DateOnly today) =>
+        _invoices.Where(i => i.Due < today && !i.Reminded);
 
     /// <summary>Mark the invoice as reminded so that the next run skips it.</summary>
     public void MarkReminded(string number)
diff --git a/test/Billing/LedgerTest.cs b/test/Billing/LedgerTest.cs
index dcddcdd..6b98db0 100644
--- a/test/Billing/LedgerTest.cs
+++ b/test/Billing/LedgerTest.cs
@@ -12,6 +12,7 @@ public static class LedgerTest
     {
         FindsAnInvoice();
         ListsTheOverdueInvoices();
+        SumsTheOpenAmounts();
         Console.WriteLine("LedgerTest: ok");
     }
 
@@ -46,6 +47,12 @@ public static class LedgerTest
         Check(ledger.Overdue(Today).Select(i => i.Number).SequenceEqual(new[] { "A-3" }), "reminded ones are skipped");
     }
 
+    static void SumsTheOpenAmounts()
+    {
+        Check(Sample().OpenTotal() == 390m, "total");
+        Check(new Ledger().OpenTotal() == 0m, "empty ledger");
+    }
+
     static void Check(bool ok, string what)
     {
         if (!ok)
```
