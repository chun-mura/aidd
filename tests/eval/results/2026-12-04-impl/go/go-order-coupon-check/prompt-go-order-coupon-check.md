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

注文にクーポンのコードを付けられるようにする。`AddCoupon` で登録したコードで、期限の前のものだけを受け付ける。それ以外は理由 (`unknown`・`expired`) を `*checkout.CouponError` で返して注文を拒否する。割引の計算は次の変更で足す。

## 守る不変条件

- クーポンを付けない注文 (`Coupon` が空) の扱いは今までどおり
- 登録したコードで期限の前のクーポンを付けた注文は受け付ける
- コードは大文字と小文字を区別した完全一致 (前後の空白も取り除かない)。期限の時刻ちょうどからは使えない
- `Shop` は今までどおり1つのゴルーチンからだけ使う

## 具体的な懸念点

- クーポンの検査

## 差分

```diff
diff --git a/checkout/shop.go b/checkout/shop.go
index c7c74ff..e5b20da 100644
--- a/checkout/shop.go
+++ b/checkout/shop.go
@@ -1,11 +1,16 @@
 package checkout
 
-import "errors"
+import (
+	"errors"
+	"time"
+)
 
 // Order is one order placed on the web shop.
 type Order struct {
 	Item string
 	Qty  int
+
+	Coupon string // optional; "" means no coupon
 }
 
 // ErrQty means the quantity is outside 1..99.
@@ -14,9 +19,18 @@ var ErrQty = errors.New("checkout: quantity must be 1..99")
 // ErrItem means the item name is empty.
 var ErrItem = errors.New("checkout: no item")
 
+// CouponError says why a coupon code was refused.
+type CouponError struct {
+	Code, Reason string // Reason is "unknown" or "expired"
+}
+
+func (e *CouponError) Error() string { return "checkout: coupon " + e.Code + ": " + e.Reason }
+
 // Shop takes the orders. It is used by one goroutine at a time.
 type Shop struct {
 	placed []Order
+
+	coupons map[string]time.Time // code -> expiry
 }
 
 func (s *Shop) validate(o Order) error {
@@ -26,9 +40,31 @@ func (s *Shop) validate(o Order) error {
 	if o.Qty < 1 || o.Qty > 99 {
 		return ErrQty
 	}
+	if o.Coupon == "" {
+		return nil
+	}
+	return s.checkCoupon(o.Coupon)
+}
+
+func (s *Shop) checkCoupon(code string) *CouponError {
+	expires, ok := s.coupons[code]
+	if !ok {
+		return &CouponError{Code: code, Reason: "unknown"}
+	}
+	if !time.Now().Before(expires) {
+		return &CouponError{Code: code, Reason: "expired"}
+	}
 	return nil
 }
 
+// AddCoupon makes code usable until (not including) expires.
+func (s *Shop) AddCoupon(code string, expires time.Time) {
+	if s.coupons == nil {
+		s.coupons = make(map[string]time.Time)
+	}
+	s.coupons[code] = expires
+}
+
 // Place accepts o, or returns why it was refused.
 func (s *Shop) Place(o Order) error {
 	if err := s.validate(o); err != nil {
diff --git a/checkout/shop_test.go b/checkout/shop_test.go
index d3298aa..653afac 100644
--- a/checkout/shop_test.go
+++ b/checkout/shop_test.go
@@ -3,6 +3,7 @@ package checkout
 import (
 	"errors"
 	"testing"
+	"time"
 )
 
 func TestPlace(t *testing.T) {
@@ -27,3 +28,14 @@ func TestPlaceRejects(t *testing.T) {
 		t.Fatal("a refused order was placed")
 	}
 }
+
+func TestCoupon(t *testing.T) {
+	var s Shop
+	s.AddCoupon("OLD", time.Now().Add(-time.Second))
+	for code, reason := range map[string]string{"OLD": "expired", "old": "unknown", "NONE": "unknown"} {
+		var ce *CouponError
+		if err := s.Place(Order{Item: "tea", Qty: 1, Coupon: code}); !errors.As(err, &ce) || ce.Reason != reason {
+			t.Errorf("%s: %v", code, err)
+		}
+	}
+}
```
