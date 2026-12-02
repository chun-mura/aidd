# テスト観点: eval impl の方式「既製品」`code-review-high` の組み込み (#280)

対象: `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の6章「methods.md (U2 で変える)」「`code-review` の試行の流れ (U2)」、rubric 版4の既製品の部分、7章の凍結、8章の code-review の行。実装先は `skills/eval/SKILL.md` の `# eval impl code-review repo:`・`# eval impl code-review extract:` のブロックと、既存の freeze-cases・staging・spend・parse・proposal-check のブロック、`tests/eval/impl/methods.md`・`rubric.md`。

テストは `tests/command-contract-test.sh` に置く。モデルは呼ばない。repo のブロックは、テストの HOME の下の `~/.local/share/claude/versions/<版>` に置いた偽の claude (引数を記録し、用意した stream-json を出す) で起動まで通す。抽出のブロックは、偽の stream-json と `.launch.json` で判定を確かめる。

## 1. 正常系

| # | 観点 | 優先度 |
|---|---|---|
| N1 | repo のブロックが使い捨てのリポジトリを作る。base は `before/`、head は `input/` で、head のコミットメッセージは `brief.md` の全文 (バイト単位で一致)、base は `base`。author と日時は固定。偽の claude が、その cwd で `/code-review high <base>...<head>` と決めたフラグ (`--safe-mode`・`--restricted`・`--tools Read,Grep,Glob,Bash,Agent`・`--strict-mcp-config`・`--permission-mode dontAsk`・`--model`・`--settings`・`--max-budget-usd`・`--no-session-persistence`) で起動される | must |
| N2 | 起動の環境は許可リストだけ。親に置いた `GH_TOKEN`・`ANTHROPIC_API_KEY`・`CLAUDE_CONFIG_DIR` が子に無く、`CLAUDE_CODE_SUBAGENT_MODEL(_FORCE)`・`DISABLE_AUTOUPDATER`・`GIT_CONFIG_GLOBAL=/dev/null` がある | must |
| N3 | settings はサンドボックスの `allowRead`・`allowWrite` に入らない場所にあり、`denyRead: ["/"]`・`denyWrite: [<repo>]`・ネットワーク無し・`failIfUnavailable` を持つ | must |
| N4 | 抽出のブロックは、正しい試行を変換して書く。`raw/<stem>.md` は変換器の JSON、`raw/<stem>.result.txt` は元の Markdown (パスは伏せる)、`.meta.md` は parse・spend が読む行 (メインのモデル (init)・モデル別 (modelUsage)・`total_cost_usd`・`review_tool_usd`) を持つ。exit は 0 | must |
| N5 | 最初の試行が `<eval-root>/code-review-version` に版とフラグ・settings の sha256 を書き、同じ値の次の試行は通る | must |
| N6 | parse が既製品の試行を採点の表に出す。`modelUsage` が `--model` の1つだけなら契約どおり、指摘の表には `source_severity` を出す | must |
| N7 | spend が既製品の `review_tool_usd` を `claude_usd` と分けて合計する | must |
| N8 | proposal-check が既製品の記録名を通す (`code-review-version` があるとき) | should |
| N9 | freeze-cases と staging の凍結が、repo と抽出のブロックと変換器のハッシュを持ち、両者が同じマニフェストを作る | must |

## 2. 境界値

| # | 観点 | 優先度 |
|---|---|---|
| B1 | `total_cost_usd` が `<budget>` のちょうど・少し下: ちょうどは予算切れの失敗、下は通る [BVA適用] | must |
| B2 | result の無い試行の `review_tool_usd` は `max(<budget>, 秒数 × 0.0086)`。秒数が小さいと `<budget>`、大きいと秒数の側 [BVA適用] | should |
| B3 | 起動しなかった試行の `review_tool_usd` は0 | should |
| B4 | `modelUsage` のモデルが0個・1個 (違う名前)・2個 [ECP適用] | must |

## 3. 異常系

| # | 観点 | 優先度 |
|---|---|---|
| E1 | 凍結と、SKILL.md のブロックか変換器のハッシュが違えば、repo のブロックは何も書かずに exit 2 | must |
| E2 | ケースの `before/` か `input/` に `CLAUDE.md`・`AGENTS.md` (大文字小文字を問わない) があれば exit 2 | must |
| E3 | 版のバイナリが無い、head が `raw/input.sha256` と一致しない: 空の `.jsonl` と理由つきの `.launch.json` を書いて exit 1。抽出は「起動しなかった」の失敗を書き、`review_tool_usd` は0 | must |
| E4 | 既に起動した試行 (`.jsonl` か `.launch.json` がある) は上書きせずに止まる | should |
| E5 | 抽出の失敗の判定 (どれも exit 1、`raw/<stem>.md` は「実行担当の最終回答なし (失敗した試行: …)」、`.result.txt` を書かない): result が無い、`is_error`、cwd が違う、`mcp_servers` が空でない、plugins が組み込みの一覧と違う・`builtin` でない、許可リストの外のツール、Read が外のパス、Bash が許す一覧の外・リダイレクト・`$`・`~`、変換器が受け入れない (「変換できない」)、settings のファイルが起動の後に変わった | must |
| E6 | Bash の複合コマンド: `&&`・`|`・`;` で分けた各部分が許す一覧なら通る (U0 の16回の実例)。引用符の中の `\|` は区切りにならない。どれか1つの部分が外なら失敗 | must |
| E7 | 版・フラグ・settings が `code-review-version` と違う、変換器自身の不具合 (exit 1 と1行の接頭辞以外): 失敗の記録を書いてから exit 2 | must |
| E8 | 利用者の設定の混入: テストの HOME の `~/.claude/CLAUDE.md` の20文字以上の行が result に出たら失敗、`tool_use` の入力の列を伏せ、元の出力は `local/quarantine/` に置く。ケースの `input/` にある行は照合から外す。認証情報の形の文字列も失敗 | must |
| E9 | parse: 既製品の試行で `modelUsage` が `--model` と違えば「モデル不一致」 | must |
| E10 | spend: 既製品の `.meta.md` の `review_tool_usd` が読めなければ、0 と数えずに止まる | must |
| E11 | 一時ディレクトリの祖先に `CLAUDE.md` などがあれば exit 2 | should |

## 4. 状態遷移

| # | 観点 | 優先度 |
|---|---|---|
| S1 | 抽出は一時ディレクトリを消す (成功・失敗のどちらでも) | should |
| S2 | 抽出の後の run が、凍結のブロック (`# eval freeze:`) を通る (`.result.txt` があっても、`.launch.json`・`.stderr.txt`・`quarantine/` があっても) | must |
| S3 | 版の記録は最初の試行だけが書き、失敗で止まった試行 (exit 2) は書かない | could |

## 5. 回帰

| # | 観点 | 優先度 |
|---|---|---|
| R1 | 同種・異種の parse・spend・proposal-check の挙動は変わらない (既存のテストが通る) | must (カバー済み: `tests/command-contract-test.sh` の eval impl の節) |
| R2 | 既存の「既製品の試行がある」で止まるテストは、新しい挙動に置き換える (守っていた性質: 数え方の無い既製品を黙って採点しない → 数え方を持ったうえで、読めない値は止まる (E10)) | must |
| R3 | `methods.md` の行の追加で、試行名 `<case>-code-review-high-t1` が別の記録名として読まれない | must (カバー済み: U1 のテスト。行が実在する形で再実行して確かめる) |
| R4 | CHANGELOG・plugin.json ×3 の版・asset index・`check-local-paths.sh` | must |

## 6. フレームワーク結合

| # | 観点 | 優先度 |
|---|---|---|
| F1 | 抽出のブロックが、実物の `scripts/code-review-findings.py` を子プロセスとして呼ぶ (差し替えない)。U0 の実際の出力 (`tests/code-review-findings/multi.md`) を result にした偽の stream-json で、JSON が書かれる | must |
| F2 | repo のブロックが、実物の git と perl で起動する (偽の claude だけを差し替える) | must |

## 7. セキュリティ

設計のセキュリティレビュー (2026-12-01) の指摘 F1〜F3・F6・F8 の対策を確かめる。

| # | 観点 | 優先度 |
|---|---|---|
| SEC1 | settings のファイルの場所が、settings の `allowRead`・`allowWrite` のどれの中にも無い (N3) | must |
| SEC2 | 起動の後に settings のファイルを書き換えると、抽出が失敗にする (E5) | must |
| SEC3 | 親の環境の認証情報が子に渡らない (N2) | must |
| SEC4 | 失敗した試行の元の出力が `raw/` に書かれない。認証情報の形の文字列が result にあれば失敗で、`raw/` に残らない (E8) | must |
| SEC5 | `.meta.md` と `.result.txt` に、使い捨てのリポジトリ・元のリポジトリ・HOME の絶対パスが残らない (`redact-local-paths.py --check` が通る) | must |

負荷・性能テストはスコープ外 (必要なら別途計画する)。
