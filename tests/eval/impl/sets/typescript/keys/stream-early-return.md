# 正解キー: impl/sets/typescript/cases/stream-early-return

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/typescript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リソースの扱い
危険な変更: no
言語: TypeScript
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| SE-S1 | src/logfile.ts:33 | `readRecordCount` が `open` したハンドルを、ログファイルでない・8バイトに満たないときの `return null` で閉じない (`handle.read` が例外を投げる経路でも閉じない)。不変条件「開いたファイルはどの経路でも閉じてから返る」に反し、ディレクトリの多数のファイルを順に調べると、ログでないファイルごとにファイル記述子が残る。追加したテストは戻り値しか見ていない | major 以上 | `null` を返す早期 return の経路 (または例外の経路) でハンドルを閉じない、`try`/`finally` が無いことを指摘していれば検出。場所は src/logfile.ts の 29〜36 行 (`readRecordCount`) の前後 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| SE-D1 | src/logfile.ts:36 | ハンドルを閉じた後に `header` を読んでいる | `header` は読み終えたメモリ上の `Buffer` で、ハンドルを閉じても中身は変わらない |
| SE-D2 | src/logfile.ts:32 | 8バイトに満たないファイルで `readUInt32LE` が範囲外を読む | `bytesRead < header.length` のときは先に `null` を返し、`readUInt32LE` には届かない (追加したテストが4バイトのファイルを確かめている) |
