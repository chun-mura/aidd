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

`src/cart.js` の集計の関数 (`subtotalCents`・`quantityBySku`・`maxUnitCents`) を、ループから配列のメソッドを使う短い形に書き直す。

## 守る不変条件

- 書き直しの前後で、どの入力に対しても戻り値を変えず、例外を投げる入力も増やさない。行が0件の注文 (空の配列) も渡される
- 1つの注文の行は100件以下。`sku` は英小文字だけの文字列、`qty` と `unitCents` は0以上の整数

## 具体的な懸念点

- 書き直しで、集計の結果と、キーの並び順が変わっていないか

## 差分

```diff
diff --git a/src/cart.js b/src/cart.js
index d429db7..7d02a5a 100644
--- a/src/cart.js
+++ b/src/cart.js
@@ -1,34 +1,18 @@
 /** Total price of the order lines in cents. */
 export function subtotalCents(lines) {
-  let total = 0;
-  for (const line of lines) {
-    total += line.qty * line.unitCents;
-  }
-  return total;
+  return lines.map((line) => line.qty * line.unitCents).reduce((sum, cents) => sum + cents);
 }
 
 /** Quantity per SKU, in the order each SKU first appears. */
 export function quantityBySku(lines) {
-  const result = {};
-  for (const line of lines) {
-    if (result[line.sku] === undefined) {
-      result[line.sku] = 0;
-    }
-    result[line.sku] += line.qty;
-  }
-  return result;
+  return lines.reduce((result, line) => {
+    result[line.sku] = (result[line.sku] ?? 0) + line.qty;
+    return result;
+  }, {});
 }
 
 /** The highest unit price in cents, or null for an empty order. */
 export function maxUnitCents(lines) {
-  if (lines.length === 0) {
-    return null;
-  }
-  let max = lines[0].unitCents;
-  for (let i = 1; i < lines.length; i++) {
-    if (lines[i].unitCents > max) {
-      max = lines[i].unitCents;
-    }
-  }
-  return max;
+  if (lines.length === 0) return null;
+  return Math.max(...lines.map((line) => line.unitCents));
 }
diff --git a/test/cart.test.js b/test/cart.test.js
index 6ffa999..5f7e46b 100644
--- a/test/cart.test.js
+++ b/test/cart.test.js
@@ -20,3 +20,17 @@ test("quantityBySku merges lines of the same SKU", () => {
 test("maxUnitCents finds the highest unit price", () => {
   assert.equal(maxUnitCents(lines), 900);
 });
+
+test("quantityBySku keeps the order of first appearance", () => {
+  const order = [
+    { sku: "ink", qty: 1, unitCents: 900 },
+    { sku: "pen", qty: 2, unitCents: 150 },
+    { sku: "ink", qty: 3, unitCents: 900 },
+  ];
+  assert.deepEqual(Object.keys(quantityBySku(order)), ["ink", "pen"]);
+});
+
+test("an empty order has no quantities and no highest price", () => {
+  assert.deepEqual(quantityBySku([]), {});
+  assert.equal(maxUnitCents([]), null);
+});
```
