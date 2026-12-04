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

API の呼び出しごとに、既定のヘッダーの一部 (`Accept` など) を差し替えたり足したりできるよう、`HeaderSet.With` を足す。

## 守る不変条件

- ヘッダー名は大文字小文字を区別しない (RFC 9110)。`With` でも、表記の違う同じ名前のヘッダーは置き換える
- `With` は元の `HeaderSet` を変えない

## 具体的な懸念点

- 上書きの扱い

## 差分

```diff
diff --git a/src/Http/HeaderSet.cs b/src/Http/HeaderSet.cs
index 075d093..b156d1a 100644
--- a/src/Http/HeaderSet.cs
+++ b/src/Http/HeaderSet.cs
@@ -35,6 +35,21 @@ public sealed class HeaderSet
     /// <summary>A copy that can be changed without changing this set.</summary>
     public HeaderSet Clone() => new(new Dictionary<string, string>(_values, _values.Comparer));
 
+    /// <summary>
+    /// A copy with the overrides applied: an override replaces the header of the same name and
+    /// the other headers are kept. This set is left unchanged.
+    /// </summary>
+    public HeaderSet With(IReadOnlyDictionary<string, string> overrides)
+    {
+        ArgumentNullException.ThrowIfNull(overrides);
+        var merged = new HeaderSet(new Dictionary<string, string>(_values));
+        foreach (var (name, value) in overrides)
+        {
+            merged.Set(name, value);
+        }
+        return merged;
+    }
+
     /// <summary>The header lines in the order the names were first set.</summary>
     public IEnumerable<string> Lines()
     {
diff --git a/test/Http/HeaderSetTest.cs b/test/Http/HeaderSetTest.cs
index d4f4eca..aea1610 100644
--- a/test/Http/HeaderSetTest.cs
+++ b/test/Http/HeaderSetTest.cs
@@ -1,4 +1,5 @@
 using System;
+using System.Collections.Generic;
 using System.Linq;
 
 namespace Http;
@@ -9,6 +10,7 @@ public static class HeaderSetTest
     {
         NamesIgnoreCase();
         CloneIsSeparate();
+        WithReplacesAndKeeps();
         Console.WriteLine("HeaderSetTest: ok");
     }
 
@@ -29,6 +31,30 @@ public static class HeaderSetTest
         Check(defaults.Get("X-Trace") == null && copy.Get("x-trace") == "1", "clone");
     }
 
+    static void WithReplacesAndKeeps()
+    {
+        var defaults = Defaults();
+        var call = defaults.With(new Dictionary<string, string>
+        {
+            ["Accept"] = "text/csv",
+            ["X-Request-Id"] = "42",
+        });
+        Check(call.Get("Accept") == "text/csv", "replaced");
+        Check(call.Get("User-Agent") == "shop-client/2.1", "kept");
+        Check(call.Get("X-Request-Id") == "42" && call.Count == 3, "added");
+        Check(defaults.Get("Accept") == "application/json" && defaults.Count == 2, "defaults unchanged");
+        Check(call.Lines().First() == "Accept: text/csv", "lines");
+        try
+        {
+            defaults.With(new Dictionary<string, string> { ["X:Bad"] = "1" });
+        }
+        catch (ArgumentException)
+        {
+            return;
+        }
+        throw new Exception("With accepted a bad header name");
+    }
+
     static void Check(bool ok, string what)
     {
         if (!ok)
```
