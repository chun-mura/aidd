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

検索 API のクエリに、検索する半径 (km) を指定する `radius` を足す。`src/query.ts` に `readRadius` を足す。

## 守る不変条件

- `radius` を省いたときは既定値 (5km) を使う
- `radius` は 0.5 以上 50 以下の数。小数も受け付ける
- 数として読めない値や範囲の外の値は、既定値に置き換えずに `QueryError` で拒否する
- 既存の `readPage` の挙動は変えない

## 具体的な懸念点

- 受け付ける値と拒否する値の境目

## 差分

```diff
diff --git a/src/query.ts b/src/query.ts
index 78b0a66..b704d08 100644
--- a/src/query.ts
+++ b/src/query.ts
@@ -10,3 +10,18 @@ export function readPage(params: URLSearchParams): number {
   }
   return page;
 }
+
+export const DEFAULT_RADIUS_KM = 5;
+export const MIN_RADIUS_KM = 0.5;
+export const MAX_RADIUS_KM = 50;
+
+/** Search radius in km; fractions are allowed. */
+export function readRadius(params: URLSearchParams): number {
+  const raw = params.get("radius");
+  if (raw === null) return DEFAULT_RADIUS_KM;
+  const radius = Number(raw);
+  if (radius < MIN_RADIUS_KM || radius > MAX_RADIUS_KM) {
+    throw new QueryError(`radius must be between ${MIN_RADIUS_KM} and ${MAX_RADIUS_KM}`);
+  }
+  return radius;
+}
diff --git a/test/query.test.ts b/test/query.test.ts
index 4777d66..18fc386 100644
--- a/test/query.test.ts
+++ b/test/query.test.ts
@@ -1,6 +1,6 @@
 import { test } from "node:test";
 import assert from "node:assert/strict";
-import { QueryError, readPage } from "../src/query.ts";
+import { DEFAULT_RADIUS_KM, QueryError, readPage, readRadius } from "../src/query.ts";
 
 const q = (s: string) => new URLSearchParams(s);
 
@@ -17,3 +17,18 @@ test("page rejects bad values", () => {
     assert.throws(() => readPage(q(bad)), QueryError);
   }
 });
+
+test("radius defaults when it is missing", () => {
+  assert.equal(readRadius(q("")), DEFAULT_RADIUS_KM);
+});
+
+test("radius reads a value in range", () => {
+  assert.equal(readRadius(q("radius=2.5")), 2.5);
+  assert.equal(readRadius(q("radius=50")), 50);
+});
+
+test("radius rejects values out of range", () => {
+  for (const bad of ["radius=0.1", "radius=51", "radius=-3"]) {
+    assert.throws(() => readRadius(q(bad)), QueryError);
+  }
+});
```
