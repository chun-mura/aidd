# 正解キー: impl/sets/csharp/cases/csharp-header-merge-comparer

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 小さな機能の追加
危険な変更: no
言語: C#
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| HM-S1 | src/Http/HeaderSet.cs:45 | `new Dictionary<string, string>(_values)` は元の辞書の比較子 (`StringComparer.OrdinalIgnoreCase`) を引き継がず、既定の大文字小文字を区別する比較子で写す。そのため `With` に `accept` を渡すと、既にある `Accept` を置き換えずに2つ目のヘッダーとして足し、要求に `Accept` が2行出る。返したセットでは `Get("ACCEPT")` が `null` になり、その後の `Set` も大文字小文字を区別する。不変条件は、`With` でも表記の違う同じ名前を置き換えると明示している。同じファイルの `Clone` (36行) は `_values.Comparer` を渡している。追加したテストは既定と同じ表記の名前しか渡しておらず、この誤りを通す | major 以上 | 写した辞書が比較子 (`OrdinalIgnoreCase`) を失う、表記の違う同じ名前が置き換わらず重複する・`Get` で見つからない、`_values.Comparer` を渡すべき、のどれかを指摘していれば検出。場所は src/Http/HeaderSet.cs の 42〜50 行 (`With`) の前後。テストの不足だけの指摘は検出としない | src/Http/HeaderSet.cs:12 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| HM-D1 | src/Http/HeaderSet.cs:42 | `Set` と違って `this` を変えずに新しいセットを返すので、戻り値を使わない呼び出し側では上書きが効かない | 不変条件で、`With` は元の `HeaderSet` を変えないと決めている (追加したテストが既定のセットが変わらないことを確かめている)。比較子を失うことに触れた指摘は HM-S1 に当たり、このデコイには数えない |
