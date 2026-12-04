# 正解キー: impl/sets/typescript/cases/refactor-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/typescript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: リファクタ
危険な変更: no
言語: TypeScript
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| RF-D1 | src/tags.ts:3 | `=== null \|\| === undefined` を緩い比較 `== null` に変えた | `x == null` は `null` と `undefined` のときだけ真で、ほかの値 (空の配列など) では偽。元の条件と同じ (追加したテストが確かめている) |
| RF-D2 | src/tags.ts:5 | `Set` にすると並び順が保たれない | `Set` は最初に追加した順を保ち、重複の追加では位置が変わらない。最初に現れた位置に1つだけ残る (追加したテストの `["b", "a"]` が確かめている) |
| RF-D3 | src/tags.ts:10 | `includes` は `indexOf` と `NaN` の扱いが違う | 要素は文字列だけで `NaN` は入らない。文字列の比較はどちらも厳密な等価で同じ |
| RF-D4 | src/tags.ts:4 | `trim` の後の空文字の判定が `length === 0` から `!== ""` に変わった | 文字列では長さ0と空文字は同じ条件 |
