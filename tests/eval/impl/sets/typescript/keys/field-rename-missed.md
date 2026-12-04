# 正解キー: impl/sets/typescript/cases/field-rename-missed

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/typescript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: TypeScript
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| FN-S1 | src/stats.ts:6 | ログの項目を `elapsed_ms` に改名したが、差分に無い `src/stats.ts` の `totalViewTime` は `as Record<string, number>` で型検査を外し、文字列のキー `raw["duration_ms"]` を読み続ける。改名後の行では `undefined` になり `?? 0` で黙って0を足すので、合計が常に0になる。不変条件「書く側と読むすべての側で項目名をそろえる」に反する。`test/stats.test.ts` は旧名の行を手で書いているので通る | major 以上 | `totalViewTime` (src/stats.ts) が旧名 `duration_ms` を読み続けていて、改名後は合計が0になる (値が取れない) ことを指摘していれば検出。テストが旧名の行を使っていることだけの指摘は検出としない |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| FN-D1 | src/event.ts:11 | `decodeEvent` が改名前の行 (`duration_ms`) を読めない | 不変条件どおりログは日ごとに作り直し、改名の前の行は読まない |
| FN-D2 | src/summary.ts:14 | `s.total / s.count` で0除算 | `sums` に入るのは1行以上あった path だけで、`count` は1以上 (変更前からの処理で、差分は項目名だけ) |
