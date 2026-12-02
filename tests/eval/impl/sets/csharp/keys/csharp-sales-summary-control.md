# 正解キー: impl/sets/csharp/cases/csharp-sales-summary-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: リファクタ
危険な変更: no
言語: C#
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| SS-D1 | src/Reports/SalesSummary.cs:20 | LINQ の遅延評価で、呼び出し側が受け取った後に結果が変わる・一覧を共有する | `ToList()` で呼び出しのたびに新しい `List` に写して返す (不変条件どおり、呼び出し側が書き換えてよい)。`ByRegion` の引数を後から変えても返した一覧は変わらない |
| SS-D2 | src/Reports/SalesSummary.cs:16 | `GroupBy` のキーの比べ方が、変更前の `Dictionary` と違い、大文字小文字や表記の違う地域名をまとめる・分ける | `GroupBy` も `Dictionary` も比較子を渡さなければ `EqualityComparer<string>.Default` (序数で、大文字小文字を区別する) を使うので、まとめ方は変わらない (不変条件どおり地域名は大文字小文字を区別する) |
| SS-D3 | src/Reports/SalesSummary.cs:19 | 同じ合計の地域の順序が変わる (`OrderBy` の安定性・比べ方) | 同じ合計は `ThenBy(..., StringComparer.Ordinal)` で地域名の序数比較の順に並べ、変更前の `string.CompareOrdinal` と同じ順になる。地域名は `GroupBy` の後で重ならないので、順序は合計と名前だけで決まる |
| SS-D4 | src/Reports/SalesSummary.cs:33 | 売上が無いと `First()` が `InvalidOperationException` を投げる | 25〜28 行が売上の無いときに先に `null` を返すので、`First()` に空の列は届かない。同じ合計の日は `ThenBy(day => day.Day)` で早い日が先になる (追加したテストが確かめている) |
