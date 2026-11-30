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

お知らせメールを宛先の一覧へ送るため、宛先をメール配信サービスに渡す単位 (バッチ) に分ける `toBatches` を `src/batches.js` に足す。送信の処理は、返ったバッチを順に1つずつ配信サービスに渡す。

## 守る不変条件

- 既存の `batchCount` と `checkBatchSize` の挙動は変えない
- 引数の宛先の配列は書き換えない

## 具体的な懸念点

- バッチの大きさの検査と、宛先の順序

## 差分

```diff
diff --git a/src/batches.js b/src/batches.js
index 6d08b80..f642c81 100644
--- a/src/batches.js
+++ b/src/batches.js
@@ -17,3 +17,14 @@ export function batchCount(total, size) {
   checkBatchSize(size);
   return Math.ceil(total / size);
 }
+
+/** Split the recipients into consecutive batches of `size`, keeping their order. */
+export function toBatches(recipients, size) {
+  checkBatchSize(size);
+  const batches = [];
+  const count = Math.floor(recipients.length / size);
+  for (let i = 0; i < count; i++) {
+    batches.push(recipients.slice(i * size, (i + 1) * size));
+  }
+  return batches;
+}
diff --git a/test/batches.test.js b/test/batches.test.js
index 05cb19f..5f34fa6 100644
--- a/test/batches.test.js
+++ b/test/batches.test.js
@@ -1,7 +1,7 @@
 import { test } from "node:test";
 import assert from "node:assert/strict";
 
-import { batchCount } from "../src/batches.js";
+import { batchCount, toBatches } from "../src/batches.js";
 
 test("batchCount rounds up for a partial batch", () => {
   assert.equal(batchCount(1001, 500), 3);
@@ -12,3 +12,15 @@ test("batchCount rejects sizes the provider refuses", () => {
   assert.throws(() => batchCount(10, 0), RangeError);
   assert.throws(() => batchCount(10, 501), RangeError);
 });
+
+test("toBatches keeps the order of the recipients", () => {
+  assert.deepEqual(toBatches(["a", "b", "c", "d"], 2), [["a", "b"], ["c", "d"]]);
+});
+
+test("toBatches gives no batches for no recipients", () => {
+  assert.deepEqual(toBatches([], 3), []);
+});
+
+test("toBatches checks the size", () => {
+  assert.throws(() => toBatches(["a"], 0), RangeError);
+});
```
