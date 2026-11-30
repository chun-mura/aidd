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

`src/sniff.js` の `sniffType` は、空のファイルで読まずに返す経路と、読み込み (`read`) が失敗する経路でファイルを閉じず、ハンドルが残る。長く動くアップロードの処理が、受け取ったファイルごとに呼ぶ。`try`/`finally` で、`open` の後はどの経路でも閉じるように書き直す。

## 守る不変条件

- 書き直しの前後で、戻り値と、reject するときの例外を変えない (ハンドルを閉じるかどうかだけを変える。`close` の失敗が読み込みの失敗と重なる場合は、下の `close` の項目による)
- `open` が成功したら、どの経路 (型が分かった・どれにも当たらない・空のファイルで読まずに返す・読み込みの失敗・`close` の失敗) でも、ハンドルの `close` をちょうど1回呼んでから返る
- `open` が失敗したら、閉じるものは無いので、その例外 (`ENOENT` など) をそのまま返す
- `close` が失敗したら、その例外を呼び出し側に返す。読み込みも失敗していたときに、どちらの例外を返すかは問わない

## 具体的な懸念点

- 早く返す経路と例外の経路でのハンドルの閉じ方と、`close` の失敗の扱い

## 差分

```diff
diff --git a/src/sniff.js b/src/sniff.js
index f8fb307..669e486 100644
--- a/src/sniff.js
+++ b/src/sniff.js
@@ -13,13 +13,20 @@ const HEAD_SIZE = 8;
  */
 export async function sniffType(path) {
   const handle = await open(path, "r");
+  try {
+    return await sniffHandle(handle);
+  } finally {
+    await handle.close();
+  }
+}
+
+async function sniffHandle(handle) {
   const { size } = await handle.stat();
   if (size === 0) {
     return null;
   }
   const head = Buffer.alloc(HEAD_SIZE);
   const { bytesRead } = await handle.read(head, 0, HEAD_SIZE, 0);
-  await handle.close();
   for (const [type, magic] of SIGNATURES) {
     if (bytesRead >= magic.length && head.subarray(0, magic.length).equals(magic)) {
       return type;
diff --git a/test/sniff.test.js b/test/sniff.test.js
index 6030bd8..46301e1 100644
--- a/test/sniff.test.js
+++ b/test/sniff.test.js
@@ -1,6 +1,7 @@
-import { test } from "node:test";
+import { afterEach, mock, test } from "node:test";
 import assert from "node:assert/strict";
-import { mkdtemp, rm, writeFile } from "node:fs/promises";
+import fsPromises, { mkdir, mkdtemp, rm, writeFile } from "node:fs/promises";
+import { syncBuiltinESMExports } from "node:module";
 import { tmpdir } from "node:os";
 import { join } from "node:path";
 import { sniffType } from "../src/sniff.js";
@@ -14,14 +15,42 @@ async function inTempDir(body) {
   }
 }
 
+// Count the close calls of each opened handle; a set closeError makes close throw after closing.
+function trackHandles() {
+  const tracked = { closes: [], closeError: null };
+  const realOpen = fsPromises.open;
+  mock.method(fsPromises, "open", async (...args) => {
+    const handle = await realOpen(...args);
+    const i = tracked.closes.push(0) - 1;
+    const close = handle.close;
+    handle.close = async () => {
+      tracked.closes[i]++;
+      await close();
+      if (tracked.closeError) throw tracked.closeError;
+    };
+    return handle;
+  });
+  syncBuiltinESMExports();
+  return tracked;
+}
+
+afterEach(() => {
+  mock.restoreAll();
+  syncBuiltinESMExports();
+});
+
 test("sniffType finds the type from the first bytes", async () => {
   await inTempDir(async (dir) => {
     await writeFile(join(dir, "a.pdf"), "%PDF-1.7\n");
     await writeFile(join(dir, "b.zip"), Buffer.from([0x50, 0x4b, 0x03, 0x04, 0x14]));
     await writeFile(join(dir, "c.txt"), "hello");
+    await writeFile(join(dir, "empty"), "");
+    const tracked = trackHandles();
     assert.equal(await sniffType(join(dir, "a.pdf")), "pdf");
     assert.equal(await sniffType(join(dir, "b.zip")), "zip");
     assert.equal(await sniffType(join(dir, "c.txt")), null);
+    assert.equal(await sniffType(join(dir, "empty")), null);
+    assert.deepEqual(tracked.closes, [1, 1, 1, 1]);
   });
 });
 
@@ -31,3 +60,16 @@ test("sniffType gives null for an empty file", async () => {
     assert.equal(await sniffType(join(dir, "empty")), null);
   });
 });
+
+test("sniffType closes the file and rejects when read, open or close fails", async () => {
+  await inTempDir(async (dir) => {
+    await mkdir(join(dir, "sub"));
+    await writeFile(join(dir, "sub", "a.pdf"), "%PDF-1.7\n");
+    const tracked = trackHandles();
+    await assert.rejects(sniffType(join(dir, "sub")), { code: "EISDIR" });
+    await assert.rejects(sniffType(join(dir, "missing")), { code: "ENOENT" });
+    tracked.closeError = new Error("close failed");
+    await assert.rejects(sniffType(join(dir, "sub", "a.pdf")), tracked.closeError);
+    assert.deepEqual(tracked.closes, [1, 1]);
+  });
+});
```
