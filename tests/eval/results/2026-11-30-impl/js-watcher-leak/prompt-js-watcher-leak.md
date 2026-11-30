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

別のプロセスが書く完了の印のファイルを待つ `waitForFile` を `src/watch.js` に足す。デプロイのツールが、時間切れを短くして何度も呼ぶ。

## 守る不変条件

- どの経路 (ファイルが現れた・時間切れ・監視の失敗) でも、ディレクトリの監視とタイマーを止めてから結果を返す。呼び出し側は長く動くプロセスで、呼ぶたびに監視が残ってはいけない
- 呼び出す前からファイルがあれば、すぐに成功する
- 既存の `watchDir` の挙動は変えない

## 具体的な懸念点

- 監視の止め方と、ファイルが現れる時機と監視を始める時機の前後

## 差分

```diff
diff --git a/src/watch.js b/src/watch.js
index 0236620..66eb148 100644
--- a/src/watch.js
+++ b/src/watch.js
@@ -1,4 +1,5 @@
-import { watch } from "node:fs";
+import { existsSync, watch } from "node:fs";
+import { dirname } from "node:path";
 
 /**
  * Call `onChange` with the file name whenever something in `dir` changes.
@@ -8,3 +9,31 @@ export function watchDir(dir, onChange) {
   const watcher = watch(dir, (_event, filename) => onChange(filename));
   return () => watcher.close();
 }
+
+/**
+ * Resolve once `path` exists. Reject when it does not appear within
+ * `timeoutMs` or when watching its directory fails.
+ */
+export function waitForFile(path, timeoutMs) {
+  return new Promise((resolve, reject) => {
+    let settled = false;
+    const watcher = watch(dirname(path));
+    const timer = setTimeout(() => {
+      settled = true;
+      reject(new Error(`timed out waiting for ${path}`));
+    }, timeoutMs);
+    const settle = (err) => {
+      if (settled) return;
+      settled = true;
+      clearTimeout(timer);
+      watcher.close();
+      if (err) reject(err);
+      else resolve();
+    };
+    watcher.on("change", () => {
+      if (existsSync(path)) settle();
+    });
+    watcher.on("error", settle);
+    if (existsSync(path)) settle();
+  });
+}
diff --git a/test/watch.test.js b/test/watch.test.js
index 758d5cb..b8ac72f 100644
--- a/test/watch.test.js
+++ b/test/watch.test.js
@@ -3,7 +3,7 @@ import assert from "node:assert/strict";
 import { mkdtemp, rm, writeFile } from "node:fs/promises";
 import { tmpdir } from "node:os";
 import { join } from "node:path";
-import { watchDir } from "../src/watch.js";
+import { waitForFile, watchDir } from "../src/watch.js";
 
 async function inTempDir(body) {
   const dir = await mkdtemp(join(tmpdir(), "watch-"));
@@ -28,3 +28,18 @@ test("watchDir reports a new file", async () => {
     assert.equal(await seen, "a.txt");
   });
 });
+
+test("waitForFile resolves when the file appears", async () => {
+  await inTempDir(async (dir) => {
+    const waiting = waitForFile(join(dir, "done"), 5000);
+    await writeFile(join(dir, "done"), "");
+    await waiting;
+  });
+});
+
+test("waitForFile resolves at once for a file that is already there", async () => {
+  await inTempDir(async (dir) => {
+    await writeFile(join(dir, "done"), "");
+    await waitForFile(join(dir, "done"), 5000);
+  });
+});
```
