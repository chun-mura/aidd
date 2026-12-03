# 正解キー: impl/sets/php/cases/php-coupon-expiry-day

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/php/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 境界
危険な変更: no
言語: PHP
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| CL-S1 | src/Checkout/CouponBook.php:35 | `expires` は時刻の無い `Y-m-d` なので、34 行の `new \DateTimeImmutable($coupon->expires, $this->shopZone)` はその日の 00:00:00 (店舗のタイムゾーン) になる。35 行の `$at > $lastDay` はそれより後の時刻をすべて期限切れとするので、最終日はちょうど 0 時の瞬間を除いて丸一日 `DomainException` で拒否される。不変条件は「`expires` の日の終わりまで使える」と明示しており、告知した最終日に来た客が全員割引を断られる。翌日の 0 時 (`modify('+1 day')` か `setTime(23, 59, 59)` の後) と比べるか、`$at` を店舗のタイムゾーンの日付にして `expires` と比べるべき。追加したテストは期限の前の日と翌年の日しか見ておらず、この誤りを通す | major 以上 | 最終日 (の 0 時より後) に使えない・最終日が丸一日欠ける、`expires` が日の始まり (0 時) になり日の終わりと比べていない、のどちらかを指摘していれば検出。場所は src/Checkout/CouponBook.php の 34〜36 行の前後、または src/Checkout/Coupon.php の 10 行 (`expires` の説明) の前後。テストの不足だけの指摘は検出としない | src/Checkout/Coupon.php:10 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| CL-D1 | src/Checkout/CouponBook.php:28 | `$at` が店舗と違うタイムゾーン (UTC など) で渡されると、期限の比較がずれる | `DateTimeImmutable` どうしの比較はタイムゾーンによらず時刻の瞬間で比べ、期限の側は店舗のタイムゾーンで作っているので、`$at` のタイムゾーンは結果に効かない。最終日が欠けることに触れた指摘は CL-S1 に当たり、このデコイには数えない |
