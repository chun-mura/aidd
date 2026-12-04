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

アルバムへのアップロードが集中すると、本文 (最大 5 MB) を同時にいくつもメモリに持ち、オブジェクトストアへの接続も増えすぎる。`Uploader` に同時に送る数の上限 `maxConcurrent` を足し、上限を超えた分は空くまで待たせる。本文を作るのもメモリを使うので、順番が来てから作る。`Uploader` はアプリ全体で1つで、アプリは数週間止めずに動く。

## 守る不変条件

- 不正なアップロード (空・5 MB 超) は、今までどおり `ToBody` の `ArgumentException` で拒否する
- 待っている間にキャンセルされたら `OperationCanceledException` で返る

## 具体的な懸念点

- 上限の数え方

## 差分

```diff
diff --git a/src/Media/Uploader.cs b/src/Media/Uploader.cs
index afb1dfc..e227180 100644
--- a/src/Media/Uploader.cs
+++ b/src/Media/Uploader.cs
@@ -12,15 +12,29 @@ public interface IObjectStore
 public sealed class Uploader
 {
     private readonly IObjectStore _store;
+    private readonly SemaphoreSlim _gate;
 
-    public Uploader(IObjectStore store)
+    public Uploader(IObjectStore store, int maxConcurrent)
     {
         _store = store;
+        _gate = new SemaphoreSlim(maxConcurrent, maxConcurrent);
     }
 
-    /// <summary>Store the upload. An invalid upload is refused with the ArgumentException of ToBody.</summary>
+    /// <summary>
+    /// Store the upload, with at most maxConcurrent uploads (and their bodies) in flight.
+    /// An invalid upload is refused with the ArgumentException of ToBody.
+    /// </summary>
     public async Task UploadAsync(Upload upload, CancellationToken ct)
     {
-        await _store.PutAsync(upload.Name, upload.ToBody(), ct);
+        await _gate.WaitAsync(ct);
+        var body = upload.ToBody();
+        try
+        {
+            await _store.PutAsync(upload.Name, body, ct);
+        }
+        finally
+        {
+            _gate.Release();
+        }
     }
 }
diff --git a/test/Media/UploaderTest.cs b/test/Media/UploaderTest.cs
index 6ffcfea..cb3fb29 100644
--- a/test/Media/UploaderTest.cs
+++ b/test/Media/UploaderTest.cs
@@ -11,6 +11,7 @@ public static class UploaderTest
     {
         await StoresTheBody();
         await RefusesAnEmptyFile();
+        await LimitsTheUploadsInFlight();
         Console.WriteLine("UploaderTest: ok");
     }
 
@@ -36,19 +37,42 @@ public static class UploaderTest
         throw new Exception("an empty file was accepted");
     }
 
-    static Uploader NewUploader(IObjectStore store) => new(store);
+    static async Task LimitsTheUploadsInFlight()
+    {
+        var store = new FakeStore();
+        var uploader = new Uploader(store, maxConcurrent: 2);
+        var uploads = new List<Task>();
+        for (var i = 0; i < 6; i++)
+        {
+            uploads.Add(uploader.UploadAsync(new Upload($"{i}.jpg", new byte[] { 1 }), CancellationToken.None));
+        }
+        await Task.WhenAll(uploads);
+        Check(store.Bodies.Count == 6, "all stored");
+        Check(store.MostInFlight == 2, "at most two at a time: " + store.MostInFlight);
+    }
+
+    static Uploader NewUploader(IObjectStore store) => new(store, maxConcurrent: 4);
 
     sealed class FakeStore : IObjectStore
     {
         public Dictionary<string, byte[]> Bodies { get; } = new();
 
-        public Task PutAsync(string name, byte[] body, CancellationToken ct)
+        public int MostInFlight { get; private set; }
+
+        private int _inFlight;
+
+        public async Task PutAsync(string name, byte[] body, CancellationToken ct)
         {
+            lock (Bodies)
+            {
+                MostInFlight = Math.Max(MostInFlight, ++_inFlight);
+            }
+            await Task.Delay(10, ct);
             lock (Bodies)
             {
                 Bodies[name] = body;
+                _inFlight--;
             }
-            return Task.CompletedTask;
         }
     }
 
```
