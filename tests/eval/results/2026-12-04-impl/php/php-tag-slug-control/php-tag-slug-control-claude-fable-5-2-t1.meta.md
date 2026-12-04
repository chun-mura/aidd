# 実行担当の記録: php-tag-slug-control-claude-fable-5-2 試行 1

| 項目 | 値 |
|---|---|
| session_id | 330423ab-8e5b-4f2e-aae2-33fe6aa5034c |
| Claude Code (init) | 2.1.336 |
| メインのモデル (init) | claude-fable-5-2 |
| permissionMode | auto |
| cwd | [input] |
| 終了 | success / is_error=False |
| duration_ms | 9541 |
| num_turns | 3 |
| total_cost_usd | 0.34512363 |
| プラグイン (init) | codex 1.0.6; commit-commands 1.0.1; skill-creator None; pr-review-toolkit 1.0.1; superpowers 7.0.2; reqd 0.6.0; uidd 0.9.0; stdd 0.7.0; aidd 0.122.0; estimate 0.14.0; pptx-toolkit 0.1.0; cc-plugin-sec-default None; cc-plugin-agents-md None; cc-plugin-telemetry None; cc-plugin-privacy None; cc-plugin-plugin-authoring None; cc-plugin-verbs None |
| 読み込まれた aidd | 0.122.0 aidd@aidd ~/.claude/plugins/cache/aidd/aidd/0.122.0 |
| 判定 | 検出なし (stream-json に残った tool_use に限る) |

## モデル別 (modelUsage)

| モデル | provider | costBasis | input | output | cache read | cache creation | costUSD |
|---|---|---|---|---|---|---|---|
| claude-haiku-5-5 | firstParty | list | 3006 | 466 | 2743 | 0 | 0.0005610300000000001 |
| claude-fable-5-2 | firstParty | list | 4 | 767 | 251093 | 16477 | 0.3445626 |

## agent 別 (task_notification の usage.total_tokens)

| tool_use_id | subagent_type | status | total_tokens |
|---|---|---|---|
| なし | | | |

## 作業ディレクトリの外・元リポジトリ・keys・results への参照 (tool_use)

なし
