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

アンケートの点数を10点刻みの度数分布にする `histogram` (と、点数を区間に割り当てる `bucketOf`) を `src/scores.ts` に足す。

## 守る不変条件

- 点数は 0〜100 の整数
- 区間は10個。i 番目 (0始まり) は 10i 点以上 10i+10 点未満。ただし最後の区間 (9番目) は 90 点以上 100 点以下で、100 点を含む
- 0〜100 の整数でない点数は `RangeError` を投げる (黙って数えない・捨てない)
- 引数の配列は書き換えない

## 具体的な懸念点

- 区間の端にある点数 (0 点・各区間の境目・100 点) の扱い

## 差分

```diff
diff --git a/src/scores.ts b/src/scores.ts
index 9f0be63..f868725 100644
--- a/src/scores.ts
+++ b/src/scores.ts
@@ -5,3 +5,22 @@ export function average(scores: readonly number[]): number {
   }
   return scores.reduce((sum, s) => sum + s, 0) / scores.length;
 }
+
+export const BUCKET_COUNT = 10;
+
+/** Index of the 10-point bucket a score falls in. 100 goes in the last one. */
+export function bucketOf(score: number): number {
+  if (!Number.isInteger(score) || score < 0 || score > 100) {
+    throw new RangeError(`score out of range: ${score}`);
+  }
+  return Math.min(Math.floor(score / 10), BUCKET_COUNT - 1);
+}
+
+/** Count of scores in each 10-point bucket, lowest bucket first. */
+export function histogram(scores: readonly number[]): number[] {
+  const counts: number[] = new Array(BUCKET_COUNT).fill(0);
+  for (const score of scores) {
+    counts[bucketOf(score)] += 1;
+  }
+  return counts;
+}
diff --git a/test/scores.test.ts b/test/scores.test.ts
index 475f0cd..a91da9c 100644
--- a/test/scores.test.ts
+++ b/test/scores.test.ts
@@ -1,7 +1,7 @@
 import { test } from "node:test";
 import assert from "node:assert/strict";
 
-import { average } from "../src/scores.ts";
+import { average, bucketOf, histogram } from "../src/scores.ts";
 
 test("average of scores", () => {
   assert.equal(average([60, 80, 100]), 80);
@@ -10,3 +10,24 @@ test("average of scores", () => {
 test("average rejects an empty list", () => {
   assert.throws(() => average([]), RangeError);
 });
+
+test("bucketOf puts edge scores in the right bucket", () => {
+  assert.equal(bucketOf(0), 0);
+  assert.equal(bucketOf(9), 0);
+  assert.equal(bucketOf(10), 1);
+  assert.equal(bucketOf(89), 8);
+  assert.equal(bucketOf(90), 9);
+  assert.equal(bucketOf(100), 9);
+});
+
+test("bucketOf rejects scores outside 0 to 100", () => {
+  for (const score of [-1, 101, 50.5, Number.NaN]) {
+    assert.throws(() => bucketOf(score), RangeError);
+  }
+});
+
+test("histogram counts scores per bucket", () => {
+  const scores = [0, 15, 19, 55, 90, 100];
+  assert.deepEqual(histogram(scores), [1, 2, 0, 0, 0, 1, 0, 0, 0, 2]);
+  assert.deepEqual(scores, [0, 15, 19, 55, 90, 100]);
+});
```
