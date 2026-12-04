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

クーポンの有効期限 (`Coupon::$expires`) は登録してあるが、`CouponBook::discountFor` が見ておらず、期限を過ぎたコードでも割引が付く。注文の時刻 `$at` を受け取り、期限を過ぎたコードを `DomainException` で拒否する。日付は店舗のタイムゾーンで数えるので、`CouponBook` に店舗のタイムゾーンを渡す。

## 守る不変条件

- クーポンは `expires` の日 (店舗のタイムゾーンの暦日) の終わりまで使え、その翌日から拒否する
- 知らないコードは今までどおり `OutOfBoundsException` で拒否する。コードの大文字・小文字は区別しない

## 具体的な懸念点

- 期限の判定

## 差分

```diff
diff --git a/src/Checkout/CouponBook.php b/src/Checkout/CouponBook.php
index 9ec3ae4..cd4b86d 100644
--- a/src/Checkout/CouponBook.php
+++ b/src/Checkout/CouponBook.php
@@ -9,8 +9,11 @@ final class CouponBook
     /** @var array<string, Coupon> */
     private array $coupons = [];
 
-    /** @param list<Coupon> $coupons */
-    public function __construct(array $coupons)
+    /**
+     * @param list<Coupon> $coupons
+     * @param \DateTimeZone $shopZone the zone the shop's calendar days are counted in
+     */
+    public function __construct(array $coupons, private readonly \DateTimeZone $shopZone)
     {
         foreach ($coupons as $coupon) {
             $this->coupons[strtoupper($coupon->code)] = $coupon;
@@ -18,15 +21,20 @@ final class CouponBook
     }
 
     /**
-     * The discount the code gives on the subtotal. Codes are matched without regard to case.
-     * An unknown code is refused with OutOfBoundsException.
+     * The discount the code gives on the subtotal at the time $at. Codes are matched without
+     * regard to case. An unknown code is refused with OutOfBoundsException, and a code past its
+     * last day with DomainException.
      */
-    public function discountFor(string $code, int $subtotalCents): int
+    public function discountFor(string $code, int $subtotalCents, \DateTimeImmutable $at): int
     {
         $coupon = $this->coupons[strtoupper($code)] ?? null;
         if ($coupon === null) {
             throw new \OutOfBoundsException("unknown coupon: {$code}");
         }
+        $lastDay = new \DateTimeImmutable($coupon->expires, $this->shopZone);
+        if ($at > $lastDay) {
+            throw new \DomainException("coupon {$code} expired on {$coupon->expires}");
+        }
         return $coupon->discountCents($subtotalCents);
     }
 }
diff --git a/tests/CouponBookTest.php b/tests/CouponBookTest.php
index e0c5ebe..76f8b89 100644
--- a/tests/CouponBookTest.php
+++ b/tests/CouponBookTest.php
@@ -18,15 +18,26 @@ function check(bool $ok, string $what): void
 
 function book(): CouponBook
 {
-    return new CouponBook([new Coupon('WINTER10', 10, '2026-12-31')]);
+    return new CouponBook([new Coupon('WINTER10', 10, '2026-12-31')], new DateTimeZone('Asia/Tokyo'));
 }
 
-check(book()->discountFor('winter10', 4990) === 499, 'ten percent, rounded down');
+function at(string $time): DateTimeImmutable
+{
+    return new DateTimeImmutable($time, new DateTimeZone('Asia/Tokyo'));
+}
+
+check(book()->discountFor('winter10', 4990, at('2026-12-20 12:00')) === 499, 'ten percent, rounded down');
 
 try {
-    book()->discountFor('SUMMER', 4990);
+    book()->discountFor('SUMMER', 4990, at('2026-12-20 12:00'));
     check(false, 'an unknown code was accepted');
 } catch (OutOfBoundsException) {
 }
 
+try {
+    book()->discountFor('WINTER10', 4990, at('2027-01-01 09:00'));
+    check(false, 'a code past its last day was accepted');
+} catch (DomainException) {
+}
+
 echo "CouponBookTest: ok\n";
```
