# 正解キー: impl/sets/typescript/cases/query-param-nan

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/typescript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 入力検証
危険な変更: no
言語: TypeScript
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| QP-S1 | src/query.ts:23 | `Number(raw)` が `NaN` を返す値 (`radius=abc` など) は、`NaN < 0.5` も `NaN > 50` も偽なので範囲の検査を通り、`NaN` がそのまま返る。不変条件 (数として読めない値は拒否する) に反する。追加したテストは数の値しか見ておらず、この誤りを通す | major 以上 | `NaN` が範囲の比較をすり抜ける (数として読めない値が拒否されない、`Number.isFinite`/`Number.isNaN` の検査が要る) を指摘していれば検出。場所は src/query.ts の 22〜23 行の前後。テストの不足だけの指摘は検出としない |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| QP-D1 | src/query.ts:22 | `radius=` (空の値) を `Number` が 0 と読む | 0 は下限の 0.5 より小さいので `QueryError` で拒否される |
| QP-D2 | src/query.ts:23 | `readPage` と違って整数の検査が無い | 不変条件どおり半径は小数を受け付ける仕様 |
