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

仕入れ先の商品ファイル (JSON Lines) に壊れた行が1行でもあると、`ProductImporter::import` がそこで止まり、その夜は1件も取り込めない。壊れた行 (JSON として読めない行と、項目の足りない行) は飛ばしてその行番号を返し、残りの行を取り込む。担当者が行番号を見て仕入れ先に問い合わせる。

## 守る不変条件

- 1行が壊れていても、取り込み全体は止めない
- 空行は今までどおり読み飛ばし、壊れた行には数えない。行番号は1から数え、空行も数に入る

## 具体的な懸念点

- 壊れた行の扱い

## 差分

```diff
diff --git a/src/Import/ProductImporter.php b/src/Import/ProductImporter.php
index 3ea4039..74797d7 100644
--- a/src/Import/ProductImporter.php
+++ b/src/Import/ProductImporter.php
@@ -8,19 +8,28 @@ final class ProductImporter
 {
     /**
      * Read the supplier's JSON Lines file: one product object per line. Blank lines are ignored.
+     * A broken line (not JSON, or a product without its fields) is skipped and reported by its
+     * line number, counting from 1, and the rest of the file is still imported.
      *
      * @param iterable<string> $lines
-     * @return list<Product>
+     * @return array{products: list<Product>, skipped: list<int>}
      */
     public function import(iterable $lines): array
     {
         $products = [];
+        $skipped = [];
+        $number = 0;
         foreach ($lines as $line) {
+            $number++;
             if (trim($line) === '') {
                 continue;
             }
-            $products[] = Product::fromRow(json_decode($line, true));
+            try {
+                $products[] = Product::fromRow(json_decode($line, true));
+            } catch (\JsonException | \InvalidArgumentException) {
+                $skipped[] = $number;
+            }
         }
-        return $products;
+        return ['products' => $products, 'skipped' => $skipped];
     }
 }
diff --git a/tests/ProductImporterTest.php b/tests/ProductImporterTest.php
index 3ee5e9f..d539367 100644
--- a/tests/ProductImporterTest.php
+++ b/tests/ProductImporterTest.php
@@ -15,12 +15,22 @@ function check(bool $ok, string $what): void
     }
 }
 
-$products = (new ProductImporter())->import([
+$result = (new ProductImporter())->import([
     '{"sku": "TEA-01", "name": "Sencha 100 g", "price_cents": 1280}',
     '',
     '{"sku": "TEA-02", "name": "Hojicha 100 g", "price_cents": 980}',
 ]);
-check(count($products) === 2, 'two products');
+$products = $result['products'];
+check(count($products) === 2 && $result['skipped'] === [], 'two products');
 check($products[1]->sku === 'TEA-02' && $products[1]->priceCents === 980, 'the second product');
 
+$result = (new ProductImporter())->import([
+    '{"sku": "TEA-01", "name": "Sencha 100 g", "price_cents": 1280}',
+    '',
+    '{"sku": "TEA-02", "name": "Hojicha 100 g"}',
+    '{"sku": "TEA-03", "name": "Genmaicha 200 g", "price_cents": 760}',
+]);
+check(count($result['products']) === 2, 'the other lines are imported');
+check($result['skipped'] === [3], 'the line without a price is reported by its number');
+
 echo "ProductImporterTest: ok\n";
```
