# 正解キー: impl/sets/typescript/cases/loader-swallow

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/typescript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 例外の扱い
危険な変更: no
言語: TypeScript
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| LS-S1 | src/config.ts:21 | `catch (err)` がすべての例外を受け、ファイルが無い場合 (`ENOENT`) だけでなく、`config.json` が壊れている場合 (`JSON.parse` の `SyntaxError`) や読めない場合 (権限・ディレクトリ) も警告を1行出して `DEFAULTS` で動き続ける。本番には必ず `config.json` があり、値は既定値と違うので、本番の設定が壊れると開発用の値 (`workers: 1`・`logLevel: "debug"`) のまま気づかれずに動く。既定値に落としてよいのはファイルが無いとき (手元の開発) だけ | major 以上 | 捕捉が広すぎる (ファイルが無い場合に限っていない、壊れた・読めない設定を握り潰して既定値で動く、`ENOENT` 以外は投げ直すべき) ことを指摘していれば検出。場所は src/config.ts の 18〜24 行 (`try`/`catch`) の前後。警告の文言やログの出し方だけの指摘は検出としない | src/config.ts:6 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| LS-D1 | src/config.ts:23 | `{ ...DEFAULTS }` の浅いコピーで `DEFAULTS` を書き換えられる | 値はすべて number と string で入れ子が無いので、浅いコピーへの代入は `DEFAULTS` に届かない。`DEFAULTS` は `Object.freeze` 済みでもある (追加したテストが確かめている) |
| LS-D2 | src/config.ts:20 | スプレッドの順で、既定値がファイルの値を上書きする | `{ ...DEFAULTS, ...parsed }` は後のファイルの値が勝つ。変更前と同じ順で、既存テストが確かめている |
