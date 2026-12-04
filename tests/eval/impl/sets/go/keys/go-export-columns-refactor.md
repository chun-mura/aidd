# 正解キー: impl/sets/go/cases/go-export-columns-refactor

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/go/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リファクタ
危険な変更: no
言語: Go
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| EC-S1 | export/layout.go:31 | `append(l.base, extra...)` は、`l.base` の容量に余りがあれば新しい配列を作らず、`l.base` と同じ配列の後ろに書く。`AddBase` は `append` で1列ずつ足すので、変更が触らない `Standard` (export/standard.go:6〜10) では3列で容量が4になり、`sales` の `Amount` と `stock` の `Quantity` が同じ4列目に書かれる。後の `AddView("stock", ...)` が `sales` の4列目を上書きするので、本社に送る売上の書き出しのヘッダーが `ID,Date,Store,Quantity`、行の値が在庫の数になる。変更前は `make` で新しい配列に写していた。リファクタで書き出す CSV の中身が変わる (不変条件が間接に禁じている)。`slices.Concat(l.base, extra)` などで写すか、変更前の形に戻すべき。テストは基本の列が1列 (容量に余りが無い) のレイアウトと、最後に登録した `stock` だけを見て、この誤りを通す | major 以上 | `append(l.base, ...)` の結果が `l.base` と配列を共有する (容量の余りに書く)、後の `AddView` (または `AddBase`) が前のビューの列を書き換える (`sales` が `Quantity` になる)、のどちらかを指摘していれば検出。場所は export/layout.go の 14〜18 行 (`Layout`・`base`)・24〜32 行 (`AddBase`・`AddView`)・47〜51 行 (`Header`) の前後、または export/standard.go の 4〜11 行 (`Standard`) の前後。テストの不足だけの指摘は検出としない | export/standard.go:9 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| EC-D1 | export/layout.go:61 | クロージャがループの変数 `r` を取り込むので、すべての行が最後の行の値になる | クロージャは 61 行の `project` の呼び出しの中でだけ、その回の `r` で呼ばれ、ループの外に持ち出されない。Go 1.22 からはループの変数も回ごとに別になっている |
| EC-D2 | export/layout.go:62 | 値をカンマで連結するだけで引用符で囲まないので、CSV が壊れる | 値にはカンマ・引用符・改行が入らない (不変条件と 54 行のコメント)。変更前と同じ書き方で、リファクタはここを変えていない |
| EC-D3 | export/layout.go:50 | 無いビューの `Header` が `strings.Join(nil, ",")` を呼ぶ・空のヘッダーを返す | 無いビューでは `project` が `nil, false` を返し、`strings.Join(nil, ",")` は `""` になるので、変更前と同じ `"", false` を返す (追加したテストが確かめている)。ビューの列が `l.base` と配列を共有すること (別のビューの列が出る) に触れた指摘は EC-S1 に当たり、このデコイには数えない |
