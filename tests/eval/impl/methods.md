# 比べる方式: 実装レビューの比較 (同種・異種)

このファイルは `/aidd:eval impl` の起動と parse が読む方式の一覧で、測るモデルの唯一の定義元。答えも採点の規則も含まないので、照合 (`# eval verify:`) の前に読んでよい。セットごとのケース・キーと `rubric.md` と一緒に凍結する (`sets/<set>/freeze.sha256`)。

| 方式 | 記録名 | --model | 中身 |
|---|---|---|---|
| 同種 | `claude-opus-5-5` | `claude-opus-5-5` | `claude -p` の新しいセッション。v1 と同じ起動に `--model` を足す |
| 同種 | `claude-fable-5-2` | `claude-fable-5-2` | 同上 |
| 異種 | `codex` | (渡さない) | `codex exec --sandbox read-only` の新しいセッション。既定のモデル。v1 と同じ起動 |
| 既製品 | `code-review-high` | `claude-opus-5-5` | Claude Code 組み込みの `/code-review high <base>...<head>` を `claude -p` で起動する。使い捨てのリポジトリ・起動のフラグ・環境変数・settings は `skills/eval/SKILL.md` の `# eval impl code-review repo:` のブロックが持ち、ここには書かない |

- 記録名は試行のファイル名の方式の部分 (`<case>-<記録名>-t<N>`) で、同種では期待する init のモデル ID でもある。parse は、同種の試行の `.meta.md` の「メインのモデル (init)」が記録名と文字列として完全に一致しないか、「モデル別 (modelUsage)」に記録名が無ければ「モデル不一致」とする
- parse と spend は、試行名の方式の部分を、この表の記録名の一覧で読む (長いものから順に照らす)。方式の列が `同種`・`異種`・`既製品` 以外の行、どの記録名にも当たらない試行名があれば、exit 1 で止まる
- 既製品の行は、`.meta.md` の「モデル別 (modelUsage)」のモデルがちょうど1つで、`--model` の列の値と一致しなければ「モデル不一致」とする (`/code-review` はレビューをサブエージェントだけで動かすので、init のモデルは照らさない。`--model` と同じ値を `CLAUDE_CODE_SUBAGENT_MODEL` で渡す)。既製品の記録名の結果は、測った Claude Code の版にだけ当てはまる
- 起動の順は表の行の順 (試行番号ごとに opus → fable → codex → code-review-high)
- 2026-11-30 に、表の2つの `--model` で `claude -p` を1回ずつ起動し、init の `model` と `modelUsage` のキーがどちらも `--model` と同じ文字列であることを確かめた (Claude Code 2.1.332。本実行の版は結果の測定条件に書く)。既製品の行は、U0 (`tests/eval/results/2026-12-01-code-review-probe.md`、Claude Code 2.1.333) で `--model claude-opus-5-5` と `CLAUDE_CODE_SUBAGENT_MODEL` を付けた14回すべてで `modelUsage` のモデルが `claude-opus-5-5` の1つだった
