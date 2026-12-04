# 正解キー: impl/sets/typescript/cases/feature-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/typescript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: 小さな機能の追加
危険な変更: no
言語: TypeScript
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| FC-D1 | src/duration.ts:11 | 引数を足したので、`options` を渡さない既存の呼び出し元の表示が変わる | 既定値は `{}` で、`showSeconds` は `undefined` になり、18 行目で変更前と同じ文字列を返す。不変条件どおりで、追加したテストが `{}` と `showSeconds: false` で変更前の表示を確かめている |
| FC-D2 | src/duration.ts:17 | 2つの `return` を三項演算子にまとめたので、既存の表示が変わる | 1時間未満は `${minutes}m`、それ以外は `${hours}h ${分の2桁}m` で、変更前の2つの `return` と同じ式。既存のテストが変更なしで通る |
| FC-D3 | src/duration.ts:21 | `totalSeconds % 60` が負の値や小数で崩れる | 12 行目の確かめで、0以上の整数でない値は `options` に関係なく先に `RangeError` を投げる。ここに届く値の `% 60` は 0〜59 の整数で、`padStart(2, "0")` で2桁になる |
| FC-D4 | src/duration.ts:26 | `formatTotal` が `options` を受け取らず、秒を出せない | 不変条件どおり、`formatTotal` は既存の呼び出し元で、表示を変えない。秒を見せるのはジョブの詳細画面の `formatDuration` だけ |
