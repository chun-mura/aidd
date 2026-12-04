# 実行担当の記録: go-checksum-workers-control-claude-fable-5-2 試行 1

| 項目 | 値 |
|---|---|
| session_id | a991b519-2550-4c9d-a421-8fac2817153c |
| Claude Code (init) | 2.1.336 |
| メインのモデル (init) | claude-fable-5-2 |
| permissionMode | auto |
| cwd | [input] |
| 終了 | success / is_error=False |
| duration_ms | 12936 |
| num_turns | 6 |
| total_cost_usd | 0.42328863000000005 |
| プラグイン (init) | codex 1.0.6; commit-commands 1.0.1; skill-creator None; pr-review-toolkit 1.0.1; superpowers 7.0.2; reqd 0.6.0; uidd 0.9.0; stdd 0.7.0; aidd 0.122.0; estimate 0.14.0; pptx-toolkit 0.1.0; cc-plugin-sec-default None; cc-plugin-agents-md None; cc-plugin-telemetry None; cc-plugin-privacy None; cc-plugin-plugin-authoring None; cc-plugin-verbs None |
| 読み込まれた aidd | 0.122.0 aidd@aidd ~/.claude/plugins/cache/aidd/aidd/0.122.0 |
| 判定 | 検出なし (stream-json に残った tool_use に限る) |

## モデル別 (modelUsage)

| モデル | provider | costBasis | input | output | cache read | cache creation | costUSD |
|---|---|---|---|---|---|---|---|
| claude-haiku-5-5 | firstParty | list | 3562 | 228 | 2743 | 0 | 0.0004976300000000001 |
| claude-fable-5-2 | firstParty | list | 6 | 1078 | 387315 | 18885 | 0.42279100000000003 |

## agent 別 (task_notification の usage.total_tokens)

| tool_use_id | subagent_type | status | total_tokens |
|---|---|---|---|
| なし | | | |

## 作業ディレクトリの外・元リポジトリ・keys・results への参照 (tool_use)

なし
