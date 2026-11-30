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

商品の検索 API のため、名前に検索語を含む商品を1ページ分返す `searchProducts` を `src/catalog.js` に足す。API の層は、クエリ文字列の `page` と `pageSize` を数に変えて、そのまま渡す。

## 守る不変条件

- 既存の `listProducts` の挙動は変えない
- 検索語は大文字・小文字を区別せず、前後の空白を無視する。空の検索語は全商品に当たる

## 具体的な懸念点

- 検索語の照合の仕方と、ページの切り出し

## 差分

```diff
diff --git a/src/catalog.js b/src/catalog.js
index f1677d1..039d6e3 100644
--- a/src/catalog.js
+++ b/src/catalog.js
@@ -22,3 +22,12 @@ export function listProducts(products, { page = 1, pageSize = 20 } = {}) {
   const start = (page - 1) * pageSize;
   return products.slice(start, start + pageSize);
 }
+
+/** One page of the products whose name contains `query`, ignoring case. */
+export function searchProducts(products, query, { page = 1, pageSize = 20 } = {}) {
+  checkPage(page);
+  const needle = query.trim().toLowerCase();
+  const matches = products.filter((p) => p.name.toLowerCase().includes(needle));
+  const start = (page - 1) * pageSize;
+  return matches.slice(start, start + pageSize);
+}
diff --git a/test/catalog.test.js b/test/catalog.test.js
index c5b4e70..217c572 100644
--- a/test/catalog.test.js
+++ b/test/catalog.test.js
@@ -1,7 +1,7 @@
 import { test } from "node:test";
 import assert from "node:assert/strict";
 
-import { listProducts } from "../src/catalog.js";
+import { listProducts, searchProducts } from "../src/catalog.js";
 
 const products = [
   { id: 1, name: "Blue Pen" },
@@ -17,3 +17,13 @@ test("listProducts rejects pages it does not serve", () => {
   assert.throws(() => listProducts(products, { page: 0 }), RangeError);
   assert.throws(() => listProducts(products, { pageSize: 51 }), RangeError);
 });
+
+test("searchProducts ignores case and surrounding spaces", () => {
+  assert.deepEqual(searchProducts(products, "  pen ").map((p) => p.id), [1, 2]);
+});
+
+test("searchProducts pages through the matches", () => {
+  assert.deepEqual(searchProducts(products, "pen", { page: 2, pageSize: 1 }).map((p) => p.id), [2]);
+  assert.deepEqual(searchProducts(products, "", { pageSize: 2 }).map((p) => p.id), [1, 2]);
+  assert.throws(() => searchProducts(products, "pen", { page: 0 }), RangeError);
+});
```
