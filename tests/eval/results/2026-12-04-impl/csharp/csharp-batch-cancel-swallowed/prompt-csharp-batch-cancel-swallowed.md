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

運送会社が一部のバッチを拒否すると (中身の不備で 422 を返すなど)、`SendAllAsync` がそこで止まり、残りのバッチがその夜に送られない。拒否されたバッチは失敗として報告し、次のバッチに進む。失敗したバッチは、担当者が中身を確かめてから手で送り直す。

## 守る不変条件

- バッチは渡された順に送る
- 送れたバッチと失敗したバッチを `SendReport` で返す

## 具体的な懸念点

- 失敗したバッチの扱い

## 差分

```diff
diff --git a/src/Shipping/BatchSender.cs b/src/Shipping/BatchSender.cs
index 35742d3..620b8f4 100644
--- a/src/Shipping/BatchSender.cs
+++ b/src/Shipping/BatchSender.cs
@@ -18,17 +18,26 @@ public sealed class BatchSender
     }
 
     /// <summary>
-    /// Send the batches in order. Cancelling the token (the host is shutting down) stops the run
+    /// Send the batches in order. A batch the carrier refuses is reported as failed and the run
+    /// goes on with the next one. Cancelling the token (the host is shutting down) stops the run
     /// with an OperationCanceledException; the job keeps the unsent batches for its next run.
     /// </summary>
     public async Task<SendReport> SendAllAsync(IReadOnlyList<Batch> batches, CancellationToken ct)
     {
         var sent = new List<int>();
+        var failed = new List<int>();
         foreach (var batch in batches)
         {
-            await _target.SendAsync(batch, ct);
-            sent.Add(batch.Id);
+            try
+            {
+                await _target.SendAsync(batch, ct);
+                sent.Add(batch.Id);
+            }
+            catch (Exception)
+            {
+                failed.Add(batch.Id);
+            }
         }
-        return new SendReport(sent, Array.Empty<int>());
+        return new SendReport(sent, failed);
     }
 }
diff --git a/test/Shipping/BatchSenderTest.cs b/test/Shipping/BatchSenderTest.cs
index 80334a2..3fa8064 100644
--- a/test/Shipping/BatchSenderTest.cs
+++ b/test/Shipping/BatchSenderTest.cs
@@ -1,6 +1,7 @@
 using System;
 using System.Collections.Generic;
 using System.Linq;
+using System.Net.Http;
 using System.Threading;
 using System.Threading.Tasks;
 
@@ -11,6 +12,7 @@ public static class BatchSenderTest
     public static async Task Main()
     {
         await SendsEveryBatchInOrder();
+        await GoesOnAfterARefusedBatch();
         Console.WriteLine("BatchSenderTest: ok");
     }
 
@@ -22,6 +24,14 @@ public static class BatchSenderTest
         Check(report.Sent.SequenceEqual(new[] { 1, 2, 3 }) && report.Failed.Count == 0, "report");
     }
 
+    static async Task GoesOnAfterARefusedBatch()
+    {
+        var target = new FakeTarget { Refused = 2 };
+        var report = await new BatchSender(target).SendAllAsync(Batches(3), CancellationToken.None);
+        Check(report.Sent.SequenceEqual(new[] { 1, 3 }), "the others are sent");
+        Check(report.Failed.SequenceEqual(new[] { 2 }), "the refused batch is reported");
+    }
+
     static List<Batch> Batches(int count) =>
         Enumerable.Range(1, count).Select(id => new Batch(id, new[] { $"parcel-{id}" })).ToList();
 
@@ -29,9 +39,15 @@ public static class BatchSenderTest
     {
         public List<int> Received { get; } = new();
 
+        public int Refused { get; init; }
+
         public Task SendAsync(Batch batch, CancellationToken ct)
         {
             ct.ThrowIfCancellationRequested();
+            if (batch.Id == Refused)
+            {
+                throw new HttpRequestException("422 from the carrier");
+            }
             Received.Add(batch.Id);
             return Task.CompletedTask;
         }
```
