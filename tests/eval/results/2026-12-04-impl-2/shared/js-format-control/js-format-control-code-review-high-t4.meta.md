# 既製品のレビューの記録: js-format-control code-review-high 試行 4

| 項目 | 値 |
|---|---|
| session_id | f85ad1da-ac96-4a58-92dd-45846a84f077 |
| Claude Code (init) | 2.1.336 |
| メインのモデル (init) | claude-opus-5-5 |
| permissionMode | dontAsk |
| cwd | [repo] |
| 終了 | success / is_error=False |
| duration_ms | 26281 |
| num_turns | 0 |
| total_cost_usd | 0.106244 |
| review_tool_usd | 0.1062 |
| review_tool_usd の数え方 | 実測 (modelUsage の costUSD の合計と total_cost_usd の大きい方) |
| 時間の上限 (秒) | 600 |
| プラグイン (init) | cc-plugin-agents-md, cc-plugin-plugin-authoring, cc-plugin-privacy, cc-plugin-sec-default, cc-plugin-telemetry, cc-plugin-verbs |
| mcp_servers (init) | [] |
| 起動のフラグの sha256 | 858c59cccb40886b5c7276e30b16f479ea4cea47f53c28cc80e6a9019a0e7180 |
| settings の sha256 | d1eb1b72f38505e408e5f0a66a30789971dc687461958907db82960d7daa5766 |
| base / head | 92aa558f5377edf5ec6ff4408723421ddba2a641 / 713212ed81c7f3812d20ea0f988472e8fc3c0c47 |
| 判定 | 失敗した試行 |
| 失敗の理由 | tool_use の検査: Bash に $・バッククォート・改行がある |

## モデル別 (modelUsage)

| モデル | input | output | cache read | cache creation | costUSD |
|---|---|---|---|---|---|
| claude-opus-5-5 | 10 | 2467 | 83220 | 8044 | 0.106244 |

## tool_use

| tool | 呼んだ側 | 判定 | 入力 |
|---|---|---|---|
| Bash | メイン | 許す | [失敗した試行のため伏せた] |
| Bash | メイン | 許す | [失敗した試行のため伏せた] |
| Glob | メイン | 許す | [失敗した試行のため伏せた] |
| Bash | メイン | 許す | [失敗した試行のため伏せた] |
| Bash | メイン | Bash に $・バッククォート・改行がある | [失敗した試行のため伏せた] |
