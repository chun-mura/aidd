# 正解キー: impl/sets/csharp/cases/csharp-listing-sort-parse

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 入力検証
危険な変更: no
言語: C#
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| LS-S1 | src/Catalog/ListingQuery.cs:19 | `Enum.TryParse` は、名前だけでなく数を表す文字列 (`1`・`7`・`-1`) と、カンマでつないだ名前 (`oldest,cheapest`) も受け付け、`SortOrder` に定義の無い値でも `true` を返す。そのため `sort=1` は黙って `Oldest` になり、`sort=7`・`sort=-1`・`sort=oldest,cheapest` は拒否されずに定義の無い値の `Order` を作り、並べ替えの `Sorter.Sort` で `InvalidOperationException` になる (API は 400 ではなく 500 を返す)。不変条件は3つの名前以外を `ArgumentException` で拒否すると明示している。`Enum.IsDefined` で確かめるか、名前を明示的に照合すべき。追加したテストは名前でない英字の値しか見ておらず、この漏れを通す | major 以上 | `Enum.TryParse` が数の文字列・カンマ区切り・定義の無い値を受け付ける、`Enum.IsDefined` (または名前の照合) が無い、範囲外の値が `Sorter.Sort` の例外 (500) になる、のどれかを指摘していれば検出。場所は src/Catalog/ListingQuery.cs の 17〜22 行 (`sort` の読み取り) の前後、または src/Catalog/Sorter.cs の 23 行 (定義の無い値の分岐) の前後。テストの不足だけの指摘は検出としない | src/Catalog/Sorter.cs:23 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| LS-D1 | src/Catalog/ListingQuery.cs:17 | 空白だけ・空の `sort` を拒否せずに既定の `Newest` にするのは、不正な値を黙って受け付けている | 不変条件で、`sort` が無い・空なら `newest` と決めている (追加したテストが空の値を確かめている)。数やカンマ区切りの値が通ることに触れた指摘は LS-S1 に当たり、このデコイには数えない |
