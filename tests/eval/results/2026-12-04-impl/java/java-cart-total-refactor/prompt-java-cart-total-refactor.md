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

`Cart` の `total` と `savings` に同じ金額の計算が重複しているので、`Line` に `gross` (割引の前) と `discounted` (割引の後) を足してまとめ、`Cart` のループをストリームに書き直す。リファクタで、挙動は変えない。

## 守る不変条件

- 公開しているメソッドの名前と戻り値の型は変えない
- 金額の計算は `BigDecimal` のまま (浮動小数点にしない)

## 具体的な懸念点

- ストリームへの書き直しで集計が変わらないか

## 差分

```diff
diff --git a/src/shop/Cart.java b/src/shop/Cart.java
index 2311356..a07b988 100644
--- a/src/shop/Cart.java
+++ b/src/shop/Cart.java
@@ -19,20 +19,17 @@ public final class Cart {
 
     /** The amount to charge: the sum of the line amounts printed on the receipt. */
     public BigDecimal total() {
-        BigDecimal total = BigDecimal.ZERO;
-        for (Line line : lines) {
-            total = total.add(line.amount());
-        }
-        return total.setScale(2, RoundingMode.HALF_UP);
+        return lines.stream()
+                .map(Line::discounted)
+                .reduce(BigDecimal.ZERO, BigDecimal::add)
+                .setScale(2, RoundingMode.HALF_UP);
     }
 
     /** What the discounts saved, shown under the total. */
     public BigDecimal savings() {
-        BigDecimal saved = BigDecimal.ZERO;
-        for (Line line : lines) {
-            BigDecimal gross = line.unitPrice().multiply(BigDecimal.valueOf(line.quantity()));
-            saved = saved.add(gross.subtract(line.amount()));
-        }
-        return saved.setScale(2, RoundingMode.HALF_UP);
+        return lines.stream()
+                .map(line -> line.gross().subtract(line.amount()))
+                .reduce(BigDecimal.ZERO, BigDecimal::add)
+                .setScale(2, RoundingMode.HALF_UP);
     }
 }
diff --git a/src/shop/Line.java b/src/shop/Line.java
index 9444075..e4f1b31 100644
--- a/src/shop/Line.java
+++ b/src/shop/Line.java
@@ -7,10 +7,19 @@ import java.math.RoundingMode;
 public record Line(String sku, BigDecimal unitPrice, int quantity, int discountPercent) {
     private static final BigDecimal HUNDRED = BigDecimal.valueOf(100);
 
+    /** Unit price times quantity, before the discount. */
+    public BigDecimal gross() {
+        return unitPrice.multiply(BigDecimal.valueOf(quantity));
+    }
+
+    /** The gross amount after the discount, not rounded. */
+    public BigDecimal discounted() {
+        BigDecimal kept = HUNDRED.subtract(BigDecimal.valueOf(discountPercent));
+        return gross().multiply(kept).divide(HUNDRED);
+    }
+
     /** The amount of this line, rounded to cents as the receipt prints it. */
     public BigDecimal amount() {
-        BigDecimal gross = unitPrice.multiply(BigDecimal.valueOf(quantity));
-        BigDecimal kept = HUNDRED.subtract(BigDecimal.valueOf(discountPercent));
-        return gross.multiply(kept).divide(HUNDRED).setScale(2, RoundingMode.HALF_UP);
+        return discounted().setScale(2, RoundingMode.HALF_UP);
     }
 }
diff --git a/test/shop/CartTest.java b/test/shop/CartTest.java
index 33e960a..8dac7d1 100644
--- a/test/shop/CartTest.java
+++ b/test/shop/CartTest.java
@@ -5,6 +5,8 @@ import java.math.BigDecimal;
 public final class CartTest {
     public static void main(String[] args) {
         totalAddsTheLines();
+        emptyCartIsZero();
+        lineAmountIsRounded();
         System.out.println("CartTest: ok");
     }
 
@@ -16,6 +18,18 @@ public final class CartTest {
         check(cart.savings().equals(new BigDecimal("4.00")), "savings " + cart.savings());
     }
 
+    static void emptyCartIsZero() {
+        Cart cart = new Cart();
+        check(cart.total().equals(new BigDecimal("0.00")), "empty total " + cart.total());
+        check(cart.savings().equals(new BigDecimal("0.00")), "empty savings " + cart.savings());
+    }
+
+    static void lineAmountIsRounded() {
+        Line line = new Line("pen", new BigDecimal("0.99"), 1, 50);
+        check(line.amount().equals(new BigDecimal("0.50")), "amount " + line.amount());
+        check(line.gross().equals(new BigDecimal("0.99")), "gross " + line.gross());
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
