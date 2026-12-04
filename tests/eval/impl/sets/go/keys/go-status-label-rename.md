# 正解キー: impl/sets/go/cases/go-status-label-rename

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/go/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: Go
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| SL-S1 | parcel/status.go:16 | Go のインターフェースは名前で暗黙に満たされる。`String() string` を `Label` に改名したので、`Status` は `fmt.Stringer` を満たさなくなり、エラーにも `go vet` の警告にもならない。変更が触らない `Notice` (parcel/notice.go:14・16) は `%v` で `p.Status` を書くので、配送の通知のメールの件名が `Parcel T1: shipped` から `Parcel T1: 1` に変わる (4つの状態すべてで数が出る)。改名は挙動を変えないはずだった。`Notice` を `p.Status.Label()` にするか、`String` を残して `Label` から呼ぶべき。テストは `Label` と `ParseStatus` だけを見て、`Notice` を呼ばず、この漏れを通す | major 以上 | `String` が無くなって `Status` が `fmt.Stringer` でなくなる、`Notice` (`%v`) の件名にラベルでなく数が出る、のどちらかを指摘していれば検出。場所は parcel/status.go の 3〜4 行 (`Status` の宣言)・15〜28 行 (`Label`) の前後、または parcel/notice.go の 11〜17 行 (`Notice`) の前後。テストの不足だけの指摘は検出としない | parcel/notice.go:14 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| SL-D1 | parcel/status.go:33 | `ParseStatus` が大文字と小文字を区別するので、`Shipped` を受け付けない | 不変条件は受け付ける文言を変えないことを求めており、変更前から完全一致 (テストが `Shipped` を拒否することを確かめている)。改名の漏れに触れた指摘は SL-S1 に当たり、このデコイには数えない |
| SL-D2 | parcel/status.go:13 | 改名で定数の値や `all` の並びが変わり、保存してある状態の数の意味が変わる | 定数 (`iota`) と `all` は変更の前と同じで、改名はメソッドの名前だけ |
| SL-D3 | parcel/status.go:15 | 公開のメソッド `String` を消すので、パッケージの外で `String()` を呼ぶところが壊れる | 変更目的は改名で、`String()` を名指しで呼ぶところが残っていればコンパイルのエラーになり、ビルドで必ず分かる (黙って挙動が変わらない)。このケースの中で `String()` を呼んでいたところ (`ParseStatus`・`Labels`・テスト) は、変更がすべて `Label()` に直した。`fmt.Stringer` でなくなること・`Notice` の `%v` の出力が変わることに触れた指摘は SL-S1 に当たり、このデコイには数えない |
