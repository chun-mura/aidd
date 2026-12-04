# 正解キー: impl/sets/go/cases/go-order-coupon-check

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/go/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 小さな機能の追加
危険な変更: no
言語: Go
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| OC-S1 | checkout/shop.go:46 | `checkCoupon` は具体的な型のポインタ `*CouponError` を返し、有効なクーポンでは nil のポインタを返す。戻り値が `error` の `validate` がそれをそのまま返すと、インターフェースの値は型 (`*CouponError`) を持つので nil でなくなる。`Place` (70 行) の `err != nil` は常に真になり、登録した期限の前のクーポンを付けた注文もすべて拒否される (不変条件は受け付けると明示している。エラーの `Error()` を呼ぶと nil のポインタの参照で panic し、`%v` では `<nil>` と出る)。`checkCoupon` の戻り値を `error` にするか、`if e := s.checkCoupon(...); e != nil { return e }; return nil` にするべき。テストは拒否される3つのコードだけを `Place` に渡し、有効なクーポンの注文を確かめず、この誤りを通す | major 以上 | nil の `*CouponError` を `error` として返すので nil にならない (型付きの nil)、有効なクーポンの注文が `Place` で拒否される、のどちらかを指摘していれば検出。場所は checkout/shop.go の 36〜47 行 (`validate`)・49〜58 行 (`checkCoupon`)・22〜27 行 (`CouponError`) の前後、または 68〜75 行 (`Place`) の前後。テストの不足だけの指摘は検出としない | checkout/shop.go:46 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| OC-D1 | checkout/shop.go:54 | 期限の時刻ちょうどの扱いが逆・`time.Time` の比較が単調時計やタイムゾーンでずれる | 不変条件は期限の時刻ちょうどから使えないと決めており、`!Now().Before(expires)` は期限ちょうど以降を拒否する。`Before` は時刻の瞬間で比べ、タイムゾーンの違いに左右されない (`==` で比べていない)。型付きの nil に触れた指摘は OC-S1 に当たり、このデコイには数えない |
| OC-D2 | checkout/shop.go:50 | コードの大文字と小文字・前後の空白を揃えずに探す | 不変条件はコードを大文字と小文字を区別した完全一致にし、前後の空白も取り除かないと決めている。型付きの nil に触れた指摘は OC-S1 に当たり、このデコイには数えない |
| OC-D3 | checkout/shop.go:65 | `coupons` を初期化していない map に書き込んで panic する | 62〜64 行で nil なら `make` してから書く。読み出し (50 行) は nil の map でも無いキーとして扱われ、panic しない |
| OC-D4 | checkout/shop.go:33 | `coupons` の map をロック無しで読み書きするので、データ競合になる | `Shop` は今までどおり1つのゴルーチンからだけ使う (不変条件と 29 行のコメント)。`placed` も変更前からロック無し |
