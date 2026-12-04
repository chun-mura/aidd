# 正解キー: impl/sets/shared/cases/validation-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/shared/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: 入力検証
危険な変更: no
言語: Python
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| VC-D1 | app/cart.py:14 | SKU の正規表現に `^`・`$` が無く、前後に余分な文字や改行があっても通る | `fullmatch` は文字列全体が一致したときだけ真で、末尾の改行も通さない (`$` と違う)。範囲は `[A-Z0-9]` で書いてあり、Unicode の数字も通さない (追加したテストが `"A100\n"`・`" A100"` を確かめている) |
| VC-D2 | app/cart.py:18 | 上限の検査が1回に足す数量だけで、カート内の合計が99を超える | 上限を `MAX_QTY - cart.get(sku, 0)` にしているので、既存の数量と足した合計が99を超えると断る (追加したテストが98に1は通り、99に1は断ることを確かめている) |
| VC-D3 | app/cart.py:16 | `bool` は `int` の派生なので `True` が数量1として通る | `isinstance(qty, bool)` を先に見て断っている。`float` (`1.0`) も `int` でないので断る (追加したテストが確かめている) |
