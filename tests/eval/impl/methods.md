# 比べる方式: 実装レビューの比較 (同種・異種)

このファイルは `/aidd:eval impl` の起動と parse が読む方式の一覧で、測るモデルの唯一の定義元。答えも採点の規則も含まないので、照合 (`# eval verify:`) の前に読んでよい。ケース・キー・`rubric.md` と一緒に凍結する (`tests/eval/impl/freeze.sha256`)。

| 方式 | 記録名 | --model | 中身 |
|---|---|---|---|
| 同種 | `claude-opus-5-5` | `claude-opus-5-5` | `claude -p` の新しいセッション。v1 と同じ起動に `--model` を足す |
| 同種 | `claude-sonnet-5-5` | `claude-sonnet-5-5` | 同上 |
| 異種 | `codex` | (渡さない) | `codex exec --sandbox read-only` の新しいセッション。既定のモデル。v1 と同じ起動 |

- 記録名は試行のファイル名の方式の部分 (`<case>-<記録名>-t<N>`) で、同種では期待する init のモデル ID でもある。parse は、同種の試行の `.meta.md` の「メインのモデル (init)」が記録名と文字列として完全に一致しないか、「モデル別 (modelUsage)」に記録名が無ければ「モデル不一致」とする
- 同種の記録名は `claude-` で始める (parse の試行名の正規表現が、これでケース名と記録名を分ける)。ほかのベンダーの同種のモデルを足すときは、parse の規則を先に直す
- 起動の順は表の行の順 (試行番号ごとに opus → sonnet → codex)
- 2026-11-29 に、表の2つの `--model` で `claude -p` を1回ずつ起動し、init の `model` と `modelUsage` のキーがどちらも `--model` と同じ文字列であることを確かめた (Claude Code 2.1.332。本実行の版は結果の測定条件に書く)
