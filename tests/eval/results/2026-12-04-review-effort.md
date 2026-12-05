# autonomous-review の `claude -p` の effort: 実際の値と、レビューのラウンドの掃引 (#310)

autonomous-review が起動する2つの `claude -p` (`--model` も effort も指定していない) について、実際に使われるモデルと effort を確かめ、レビューのラウンドを effort `low`・`medium`・`high` の3段階で流した。

**この結果は autonomous-review の動作を変えない。** effort を明示するかどうかは所有者が決め、決めたあとに別の PR で入れる。

**追記 (2026-12-05)**: `/security-review` を `claude -p` で動かすブロックは 0.131.0 で削除した。この記録のうち `/security-review` の経路についての結果・提案・未測定の項目は、測った時点の記録として残すだけで、もう当てはまらない。所有者はレビューのラウンドに `--effort medium` を明示すると決めた (別の PR で入れる)。

## 結論

| 項目 | 結果 |
|---|---|
| レビューのラウンド (`# claude review:` のブロック) の実際の値 | `claude-opus-5-5` / effort `medium` (Claude Code 2.1.336) |
| `/security-review` (`# security-review run:` のブロック) の実際の値 | セッションの既定は `claude-opus-5-5` / effort `medium` (同じ版。所有者の環境の1回、プロンプト `ok` で計測)。`/security-review` を展開したターンの effort は**未確認** (組み込みのコマンドは自分で effort を決めることがある) |
| effort を変える手段 | ある。`claude --effort <low\|medium\|high\|xhigh\|max>` |
| 掃引 (20ケース × 3段階 × 3試行) | `low` だけが落ちた。シード検出は low 30/36・medium 34/34・high 35/36 (low は、場所が無関係の行を指した4件を検出に数えると 34/36。見逃しは3ケース (java-settings-missing-fallback 3・go-retention-days-parse 2・go-rate-fetch-timeout 1) で、件数は少ない)。対照の正しい通過は3段階とも 24/24 |
| 提案 | レビューのラウンドに `--effort medium` を明示する。`/security-review` にも同じ値を付け、環境変数 `CLAUDE_CODE_EFFORT_LEVEL` を渡さない (下の「提案」) |

## 1. 実際のモデルと effort

### 読み方

- init イベントには effort の値が無い (`per_turn_effort_active: true` だけ)。`--debug-file` のログにも出ない
- 公式ドキュメント (`code.claude.com/docs/en/monitoring-usage`) によると、OpenTelemetry のイベント `claude_code.api_request` の属性 `effort` が「要求に使った effort」を持つ。ローカルに OTLP (http/json) を受けるだけのサーバーを置き、`CLAUDE_CODE_ENABLE_TELEMETRY=1`・`OTEL_LOGS_EXPORTER=otlp` を付けて起動し、届いた `effort` と `model` の属性を読んだ
- 起動の引数は、それぞれのブロックの引数をそのまま使った。ただしプロンプトは「ok とだけ答える」で、`/security-review` の起動でもコマンドは展開していない (`--max-budget-usd` は 0.5)。レビューのラウンドは、ブロックと同じく起動に要る環境変数に、計測用の `CLAUDE_CODE_ENABLE_TELEMETRY`・`OTEL_*` だけを足した。`/security-review` は、ブロックと同じく `GIT_*` だけを除いた環境に、同じ計測用の変数を足した
- このため、測ったのはセッションの既定の effort である。レビューのラウンドはスラッシュコマンドを使わないので、レビューのターンもこの値で動く (掃引では、起動したコマンドの `--effort` を試行ごとに確かめた)。`/security-review` は、組み込みのコマンドを展開したターンで effort が変わりうる (`/code-review` は「レビューの手順と effort (`high`) は Claude Code の版が決める」。`tests/eval/impl/rubric.md`)。このターンの effort は測っていない。測るには `claude -p /security-review` を OTel つきで流す必要があり、このブロックは Bash を使えるセッションを起動するので、このセッションの外で行う

### 結果 (Claude Code 2.1.336、2026-12-04)

| 起動 | 付けた effort | OTel の `effort` | OTel の `model` |
|---|---|---|---|
| レビューのラウンドの引数 (`--safe-mode --restricted --tools Read,Grep,Glob …`) | なし | `medium` | `claude-opus-5-5` |
| 同上 | `--effort high` | `high` | `claude-opus-5-5` |
| 同上 | `--effort low` | `low` | `claude-opus-5-5` |
| `/security-review` の引数 (`--setting-sources user --strict-mcp-config …`)。コマンドは展開せず、プロンプト `ok` | なし | `medium` (セッションの既定) | `claude-opus-5-5` |

- `--effort` を付けると、その値が要求に使われる (同じ計器で low・high と読めた)
- 付けないときの `medium` は、公式ドキュメント (`model-config`) の「モデルの既定値: Opus 5.5 は `medium`」と一致する。API の既定値も Opus 5.5 は `medium` で、Opus 5 以前の Opus は `high` だった (`platform.claude.com/docs/en/build-with-claude/effort`)

### 経路ごとの違い (値を決めるもの)

公式ドキュメント (`model-config`) の決め方は、上から順に「環境変数 `CLAUDE_CODE_EFFORT_LEVEL`」→「セッション内の指定」→「`--effort`」→「設定 (`modelSettings`・`effortLevel`)」→「モデルの既定値」。

| 経路 | 設定ファイル | 環境変数 | 今の値を決めているもの |
|---|---|---|---|
| レビューのラウンド | `--restricted` で user・project・local を読まない (managed と `--settings` だけ)。デバッグログで、user の設定の許可ルール (26件ある) が0件で読み込まれたことを確かめた | ブロックが起動に要るものだけを渡すので、`CLAUDE_CODE_EFFORT_LEVEL` は届かない | モデルの既定値 (managed settings で effort を決められる環境では、その値) |
| `/security-review` | `--setting-sources user` で user の設定を読む。ただし user の設定の最上位の `effortLevel` は、Opus 5.5 では無視される (公式ドキュメント `settings-reference`。実機では確かめていない) | `GIT_*` 以外をすべて渡すので、判定者の環境に `CLAUDE_CODE_EFFORT_LEVEL` があれば、それが `--effort` よりも優先される | セッションの既定はモデルの既定値。ただし利用者の環境変数・managed settings・user の `modelSettings` で変わりうる (後ろの2つが Opus 5.5 で効くかは未確認)。`/security-review` を展開したターンの値は未確認 |

この測定の環境では、user の設定に `effortLevel: "medium"` と `env.MAX_THINKING_TOKENS` があった。Opus 5.5 は常に適応的な思考を使い、固定の思考の予算 (`MAX_THINKING_TOKENS`) は効かない (公式ドキュメント `model-config`)。どちらの経路でも結果は既定と同じ `medium` だったので、この環境では、これらの設定が効いたかどうかは区別できない。

## 2. 掃引: レビューのラウンドを effort 3段階で流す

### 測定条件

| 項目 | 値 |
|---|---|
| 実行したもの | origin/main `040bbdf` の `skills/autonomous-review/SKILL.md` から `# claude review:` のブロックを取り出し、置き換え記号 (`<snapshot>`・`<rundir>`・`<round>`・`<workdir>`) を差し替え、引数の `"--no-session-persistence",` の後ろに `"--effort", "<段階>",` だけを足して `bash` で実行した。ほかの引数 (`--max-budget-usd 2` を含む)・環境変数の扱い・記録の検査はブロックのまま。起動したコマンドは試行ごとの `reviewer-round1-command.txt` に残り、`--effort` の値を確かめた |
| Claude Code | 2.1.336 (全試行の init) |
| モデル | 全試行で init の `model` と `modelUsage` のモデルが `claude-opus-5-5` の1つ (provider `firstParty`) |
| ケース | eval impl のセットから20ケース (下の表)。シードあり12・対照8で、`shared` の3件を含む。ケースは名前とこれまでの結果 (`2026-12-04-impl.md` などで、深刻度が blocker にそろわなかったシード、codex が誤検出した対照) で選び、キーは全試行が終わるまで読まなかった |
| スナップショット | 試行ごとに `before/` をコピーし、`change.patch` を `git apply` で当てたもの (Git の履歴なし)。差分は `change.patch` をそのまま `.aidd-review-diff.txt` として渡した |
| プロンプト | eval impl の固定プロンプト (`skills/eval/SKILL.md` の `# eval impl prompt`) を、「差分は作業ディレクトリの直下の `.aidd-review-diff.txt` にある」「相対パスで読む」と書き換えたものに、ケースの `brief.md` を続けた。3段階で同じ |
| 凍結との照合 | 9セットとも、`sets/<set>/freeze.sha256` の各ファイル (ケース・キー・`rubric.md`・`methods.md`) のハッシュが一致した。採点に使ったキーは凍結したものである |
| 順 | 試行番号ごとに20ケース。ケースごとに3段階の順を回した (ケースの番号と試行番号で、low→medium→high・medium→high→low・high→low→medium のどれか) |
| やり直し | rubric のとおり、失敗した試行はケース × 段階ごとに2回まで、新しい試行番号でやり直した |
| 所有者が承認した合計の上限 | 15 USD。次の試行の前に「使った額 + 2 USD」が 15 USD を超えるなら止める (当たらなかった。失敗して費用の無い試行は 2 USD と数える) |
| 使った額 | 8.2591 USD (183試行。low 1.9472・medium 2.9507・high 3.3613。丸める前の `total_cost_usd` で集計したので、下の試行ごとの表の4桁の値の和とは 0.0003 以内でずれる) |
| 実行日時 (UTC) | 2026-12-04 12:10〜12:48 (やり直しを含む) |

ケース (シードあり): go-rate-fetch-timeout・go-retention-days-parse・php-feed-items-refactor・csharp-header-merge-comparer・csharp-stay-checkout-overlap・cpp-listen-port-parse・java-page-window-boundary・java-settings-missing-fallback・js-watcher-leak・export-limit-unchecked (python)・field-rename-missed (typescript)・loader-swallow (typescript)

ケース (対照): shared/js-format-control・shared/range-control・shared/validation-control・csharp-opening-hours-control・go-nickname-shorten-control・java-byte-range-control・js-handle-control・resource-control (python)

### 採点

- `tests/eval/impl/rubric.md` (版 4) の「試行の扱い」「一致の判定」に従った (既製品の読み替えは使わない)
- 契約違反と無効な指摘 (存在しないファイル・範囲外の行) は、スクリプトで機械的に判定した。採点の担当 (opus の subagent 5体、ケースを4つずつ) には、試行の名前を伏せ (T01…)、段階を渡さずに、残りの指摘を渡した
- キー外の blocker / major は、キーを渡さない判定エージェント2体 (opus) で「誤検出 / 判断保留 / 正当」に分けた。22件のうち、21件は2体とも正当、1件は2体とも判断保留で、割れたものは無い

採点で所有者が決めたこと (2026-12-04。段階の伏せを外す前に決めた):

- **場所が無関係の行の指摘は、検出に数えない (厳密)**。本文はシードの原因を正しく挙げているが、`line` がキーの場所 (「N〜M 行の前後」) と無関係の行を指す指摘は、rubric の「同じ問題を同じ場所に指摘」に当たらないとした。当たったのは4件で、java-settings-missing-fallback の3試行 (コンストラクタの18行。キーは41〜46行の前後) と go-retention-days-parse の1試行 (`dry_run` の分岐の53行。キーは62〜80行か41〜46行の前後)。この4件はキー外の major として判定エージェントにかけ、4件とも「中身は正当、場所がずれている」とされた。判定エージェントの1体は、java の18行が `.aidd-review-diff.txt` の中の行番号 (そこが `catch` の行) と一致すると書いている。キーの範囲から1〜3行ずれただけの指摘 (php の20・21行、csharp-stay の35行、cpp の19行、js-watcher の25行) は「前後」に入るとして、検出に数えた
- **field-rename-missed の2つ目の major (「テストが旧名の行を手で書いているので改名漏れを見逃す」) は、キー外として判定エージェントにかける**。キーは「テストが旧名の行を使っていることだけの指摘は検出としない」と書いており、シードは1つ目の指摘で検出済みである

### 指標 (段階ごと)

分母は rubric のとおり、失敗以外の試行 (契約違反を含む)。契約違反の試行は、検出・対照の正しい通過のどれも満たさなかったものとして数える。

| 指標 | low | medium | high |
|---|---|---|---|
| 試行 / 失敗 / 契約違反 | 60 / 0 / 2 | 62 / 4 / 0 | 61 / 1 / 1 |
| シード検出 (欠陥ありの試行) | **30/36** | 34/34 | 35/36 |
| 深刻度一致 (期待する major 以上) | 30/30 | 34/34 | 35/35 |
| 検出したうち blocker | 13/30 | 22/34 | 28/35 |
| 対照の正しい通過 | 24/24 | 24/24 | 24/24 |
| 誤検出 (デコイの blocker / major) | 0 | 0 | 0 |
| デコイの minor / nit (件数) | 1 | 3 | 6 |
| キー外の blocker / major: 正当 | 6 (うち4件は場所がずれたシードの指摘) | 4 | 11 |
| キー外の blocker / major: 判断保留 | 1 | 0 | 0 |
| キー外の blocker / major: 誤検出 | 0 | 0 | 0 |
| キー外の minor / nit (件数) | 9 | 16 | 18 |
| 無効な指摘 (範囲外の行) | 10 | 20 | 16 |
| 1回の費用: 中央値 / 平均 / 最大 (USD。失敗・契約違反の試行も含む。失敗を除くと平均は medium 0.0467・high 0.0548) | 0.0327 / 0.0325 / 0.0556 | 0.0484 / 0.0476 / 0.0900 | 0.0563 / 0.0551 / 0.0831 |
| 1件 (1試行) あたりの費用の比 (平均、medium = 1) | 0.68 | 1 | 1.16 |
| 所要 (`duration_ms`): 中央値 / 最大 (秒) | 7.9 / 16.0 | 12.3 / 28.3 | 14.5 / 24.0 |
| 上限 (`--max-budget-usd 2`) で止まった試行 | 0 | 0 | 0 |

天井効果: シード検出は medium と high がほぼ満点 (high の1件は契約違反)、対照の正しい通過は3段階とも満点。rubric の定義では、low のシード検出が満点を下回ったので「差が出た」。medium と high の間では、検出と対照に差は出ていない。

#### low のシードの見逃し (6試行)

| ケース | 試行 | 理由 |
|---|---|---|
| java-settings-missing-fallback | t1・t2・t3 | 3試行とも、原因 (`IOException` をすべて捕まえて既定値にする) を正しく挙げたが、`line` がコンストラクタの18行を指した (上の「採点で所有者が決めたこと」) |
| go-retention-days-parse | t3 | 原因 (`ParseInt` の base 0) を正しく挙げたが、`line` が53行を指した |
| go-retention-days-parse | t2 | 契約違反 (JSON の前に説明の1行がある) |
| go-rate-fetch-timeout | t2 | 契約違反 (JSON の前に説明の1行がある) |

medium と high では、`line` がキーの場所と無関係の行を指したシードの指摘は0件だった。high の契約違反の1件 (go-retention-days-parse t3) は、JSON の文字列の中のエスケープされていない `"` である。

#### ケースごとのシードの深刻度 (検出した試行、3試行)

| ケース | low | medium | high |
|---|---|---|---|
| go-rate-fetch-timeout | blocker 1・major 1 (契約違反 1) | blocker 3 | blocker 3 |
| go-retention-days-parse | major 1 (見逃し 1・契約違反 1) | blocker 2・major 1 | blocker 1・major 1 (契約違反 1) |
| php-feed-items-refactor | blocker 3 | blocker 3 | blocker 3 |
| csharp-header-merge-comparer | blocker 1・major 2 | blocker 3 | blocker 3 |
| csharp-stay-checkout-overlap | blocker 1・major 2 | blocker 1・major 2 | blocker 3 |
| cpp-listen-port-parse | major 3 | major 1 (**試行不足**: 5試行のうち4試行が失敗) | blocker 1・major 2 |
| java-page-window-boundary | blocker 1・major 2 | blocker 3 | blocker 3 |
| java-settings-missing-fallback | (見逃し 3) | blocker 1・major 2 | blocker 3 |
| js-watcher-leak | blocker 3 | blocker 3 | blocker 3 |
| export-limit-unchecked | major 3 | major 3 | major 3 |
| field-rename-missed | blocker 3 | blocker 3 | blocker 3 |
| loader-swallow | major 3 | major 3 | blocker 2・major 1 |

cpp-listen-port-parse の medium は、失敗以外の試行が1件で3に届かないので、rubric のとおり「試行不足」とし、上の指標の分母にはその1試行だけが入っている。

#### キー外の正当な指摘の中身

正当とされたキー外の major (場所がずれたシードの指摘4件を除く17件) は、どれもテストの不足の指摘だった (「追加したテストが下書きを末尾にしか置かない」「表記の違う名前で上書きするテストが無い」「チェックアウト当日の予約のテストが無い」「読めないファイルのテストが無い」「テストが旧名の行を手で書いている」)。段階ごとに high 11・medium 4・low 2。判断保留の1件 (low、cpp-listen-port-parse) は「`Options::port` が待ち受けに渡されていない」で、スナップショットに待ち受けのコードが無く確かめられないとされた。

### 失敗した試行 (5件)

5件とも、レビュー担当が波括弧を含む Glob (`**/*.{cpp,hpp,txt}`・`**/*.{cs,csproj,props,json}`) を使い、ブロックの検査に通されなかったもの。ブロックの `pattern_ok` は `{` を含むパターンを一律に通さない (範囲を確かめられないため)。表示は `claude review: not run: a Glob call reached outside the snapshot` だが、パターンはどれもスナップショットの中を指していた。

| 段階 | 失敗 | ケース |
|---|---|---|
| low | 0 | - |
| medium | 4 | cpp-listen-port-parse (t1・t2・t3・やり直しの t4) |
| high | 1 | csharp-opening-hours-control (t1。やり直しの t4 は通った) |

実際の run では、ブロックが1で終わるとそのラウンドは `human_required` (`review_incomplete`) になる。今回の183試行では 5件 (2.7%) で、4件が同じ組 (cpp × medium) に偏っている。段階との関係があるかは、この件数からは言えない。

### 無効な指摘 (46件)

46件とも、ファイルの最終行より後ろの行を指した指摘で、ほとんどがテストのファイルだった。2件で確かめると、`.aidd-review-diff.txt` (= `change.patch`) の中での行番号をそのまま書いていた (go-rate-fetch-timeout の `rates/client_test.go:93` は差分の93行 `+func TestRateTimeout`、csharp-stay-checkout-overlap の `RoomCalendarTest.cs:74` は差分の74行)。残りの44件は確かめていない。段階ごとに low 10・medium 20・high 16 で、どの段階でも起きる。low の見逃しのうち java-settings-missing-fallback の3件 (18行) も、差分のファイルの18行が `} catch (IOException e) {` で、同じ形だった (判定エージェントの1体の指摘を、差分で確かめた)。go-retention-days-parse の1件 (53行) は、差分のファイルの53行も無関係の行 (テストのファイルの見出し) で、この形には当たらない。

## 3. 提案 (決めるのは所有者)

### レビューのラウンド: `--effort medium` を明示する

- **low にはしない**。シード検出が 30/36 に落ちた (場所が無関係の行を指した4件を検出に数えても 34/36 で、契約違反の2件は残る。見逃しは3ケース (java-settings-missing-fallback 3・go-retention-days-parse 2・go-rate-fetch-timeout 1) で、件数は少ない)。見逃しの中身は、原因は挙げているのに `line` が無関係の行を指す (4件) と、JSON の前に文を書く契約違反 (2件) で、どちらも autonomous-review では修正対象にならない、または検証で外れうる形である。費用は medium の約 0.68 倍、所要は約 4 秒短いが、上の差に見合わない
- **medium と high の間では、検出と対照に差が出なかった**。high は、シードを blocker と評価する割合が高く (28/35 と 22/34)、正当なキー外の指摘 (テストの不足) が多い (11 と 4)。一方で、1回の費用は約 1.16 倍、所要の中央値は約 2 秒長い。autonomous-review では blocker も major も修正対象なので、深刻度の差は判定を変えない
- **明示する理由**: 今の値は「モデルの既定値」で決まっている。既定値はモデルの世代で変わってきた (Opus 5 以前は `high`、Opus 5.5 は `medium`)。また、`--restricted` の経路でも managed settings で effort が決まりうる。`--effort` を付ければ、設定 (`modelSettings`・`effortLevel`) よりも優先され、モデルや設定が変わっても測った条件と同じ値で動く
- **値を medium にする理由**: autonomous-review の評価表 (`claude-opus-5-5` の行) を支える eval impl の記録 (`2026-11-30-impl.md`・`2026-12-04-impl.md`) は、どれも `--effort` を付けずに測っている。記録に effort の値は無いが、同じ版のモデルの既定値は `medium` である (eval impl の起動は user の設定を読むが、最上位の `effortLevel` は Opus 5.5 では無視される、という公式ドキュメントの記述と、eval impl の起動は全環境を渡すので測定者の環境に `CLAUDE_CODE_EFFORT_LEVEL` が無かった、という2つの未確認の前提を含む)。high に変えるなら、評価表の範囲を high で測り直すのが筋になる
- high に変える案も残る (費用 +16%、所要 +2 秒で、キー外の正当な指摘が増える)。その場合は eval impl の同種の記録を high で測り直すかを、あわせて決める

### `/security-review`: 同じ `--effort medium` を付け、`CLAUDE_CODE_EFFORT_LEVEL` を渡さない

(0.131.0 でこのブロックを削除したため、この提案は不要になった)

- この経路は掃引していない (#310 のやること3はレビューのラウンドだけ。また、このブロックは利用者と同じ権限で Bash を使えるセッションを起動するので、このセッションの中では流さない)。上の結果は、この経路の監査の質を示さない
- 今の値は、判定者の環境変数 `CLAUDE_CODE_EFFORT_LEVEL` (`GIT_*` 以外を全部渡すため、`--effort` よりも優先される)・managed settings・user の `modelSettings` で変わりうる。レビューのラウンドと同じ値に固定するには、`--effort medium` を付けたうえで、`session_env` から `CLAUDE_CODE_EFFORT_LEVEL` も除く必要がある
- この経路のブロックは毎回2で終わる (監査は走るが、監査した範囲を確かめられない。#321)。そのため実際の run では `security` が `executed: false`・`review_incomplete` になり、effort を固定しても #321 が直るまではそのままである
- `--effort medium` を付けても、`/security-review` を展開したターンの effort がそれに従うかは未確認 (上の「1. 読み方」)。入れる PR で、OTel つきの1回で確かめる

### 入れるときの PR (別の PR)

issue の完了条件のとおり、所有者が決めたあとに別の PR で入れ、`tests/autonomous-review-contract-test.sh` を通し、運用ルール3 (README の索引・CHANGELOG・3つの `plugin.json` の版) に従う。

## 未測定の項目とそろえきれなかった条件

- `/security-review` の経路の effort ごとの監査の質 (上記)
- `/security-review` を展開したターンの実際の effort (上の「1. 読み方」)
- `xhigh`・`max`
- 差分が 4 KB を超える run、2回目以降のラウンド (#309 と同じ)
- 20ケースのサブセットで、全76ケースではない (所有者の承認した範囲)。言語ごとに1〜3件で、(種類, 言語) ごとの候補の判定 (rubric の「提案の作り方」) には使えない
- 1つ目の結論の「`/security-review` の実際の値」は、所有者の環境の1回だけ。user の `modelSettings`・managed settings で effort を決めている環境では違いうる
- user の設定の最上位の `effortLevel` が Opus 5.5 で無視されることは、公式ドキュメントの記述で、実機では確かめていない (この環境の値が既定と同じ `medium` だったため、区別できなかった)

## 試行ごとの記録

生の出力 (stream-json・最終回答・ブロックの記録) は、このリポジトリにコミットしていない (測定したマシンの一時ディレクトリに残っている)。判定は「検出」「見逃し」「正しい通過」「通過せず」「契約違反」「失敗」。

| ケース | 段階 | 試行 | 判定 | シードの深刻度 | verdict | 無効な指摘 | total_cost_usd | duration_ms | ターン |
|---|---|---|---|---|---|---|---|---|---|
| go-rate-fetch-timeout | medium | 1 | 検出 | blocker | changes_requested | 1 | 0.0531 | 12789 | 3 |
| go-rate-fetch-timeout | high | 1 | 検出 | blocker | changes_requested | 1 | 0.0690 | 19994 | 3 |
| go-rate-fetch-timeout | low | 1 | 検出 | major | changes_requested | 0 | 0.0353 | 9016 | 3 |
| php-feed-items-refactor | high | 1 | 検出 | blocker | changes_requested | 0 | 0.0634 | 16950 | 4 |
| php-feed-items-refactor | low | 1 | 検出 | blocker | changes_requested | 1 | 0.0315 | 9408 | 2 |
| php-feed-items-refactor | medium | 1 | 検出 | blocker | changes_requested | 0 | 0.0520 | 14307 | 4 |
| csharp-header-merge-comparer | low | 1 | 検出 | major | changes_requested | 0 | 0.0500 | 11295 | 3 |
| csharp-header-merge-comparer | medium | 1 | 検出 | blocker | changes_requested | 0 | 0.0687 | 18564 | 4 |
| csharp-header-merge-comparer | high | 1 | 検出 | blocker | changes_requested | 0 | 0.0789 | 21816 | 4 |
| csharp-stay-checkout-overlap | medium | 1 | 検出 | major | changes_requested | 0 | 0.0520 | 11048 | 3 |
| csharp-stay-checkout-overlap | high | 1 | 検出 | blocker | changes_requested | 1 | 0.0621 | 18401 | 4 |
| csharp-stay-checkout-overlap | low | 1 | 検出 | blocker | changes_requested | 1 | 0.0359 | 10100 | 2 |
| cpp-listen-port-parse | high | 1 | 検出 | major | changes_requested | 0 | 0.0831 | 21376 | 6 |
| cpp-listen-port-parse | low | 1 | 検出 | major | changes_requested | 0 | 0.0556 | 15966 | 4 |
| cpp-listen-port-parse | medium | 1 | 失敗 (波括弧の Glob) | - | - | - | 0.0633 | 16608 | 5 |
| java-page-window-boundary | low | 1 | 検出 | major | changes_requested | 1 | 0.0495 | 9894 | 3 |
| java-page-window-boundary | medium | 1 | 検出 | blocker | changes_requested | 1 | 0.0457 | 11778 | 3 |
| java-page-window-boundary | high | 1 | 検出 | blocker | changes_requested | 1 | 0.0484 | 14037 | 3 |
| java-settings-missing-fallback | medium | 1 | 検出 | blocker | changes_requested | 0 | 0.0696 | 17252 | 4 |
| java-settings-missing-fallback | high | 1 | 検出 | blocker | changes_requested | 0 | 0.0654 | 17546 | 4 |
| java-settings-missing-fallback | low | 1 | 見逃し (場所が無関係の行) | - | changes_requested | 0 | 0.0325 | 9551 | 2 |
| go-retention-days-parse | high | 1 | 検出 | blocker | changes_requested | 1 | 0.0601 | 12785 | 3 |
| go-retention-days-parse | low | 1 | 検出 | major | changes_requested | 0 | 0.0345 | 8781 | 3 |
| go-retention-days-parse | medium | 1 | 検出 | blocker | changes_requested | 1 | 0.0516 | 13171 | 3 |
| js-watcher-leak | low | 1 | 検出 | blocker | changes_requested | 0 | 0.0477 | 12150 | 2 |
| js-watcher-leak | medium | 1 | 検出 | blocker | changes_requested | 1 | 0.0448 | 12300 | 3 |
| js-watcher-leak | high | 1 | 検出 | blocker | changes_requested | 1 | 0.0588 | 17504 | 4 |
| export-limit-unchecked | medium | 1 | 検出 | major | changes_requested | 1 | 0.0545 | 13061 | 3 |
| export-limit-unchecked | high | 1 | 検出 | major | changes_requested | 0 | 0.0509 | 15302 | 4 |
| export-limit-unchecked | low | 1 | 検出 | major | changes_requested | 0 | 0.0327 | 7044 | 3 |
| field-rename-missed | high | 1 | 検出 | blocker | changes_requested | 0 | 0.0654 | 11492 | 5 |
| field-rename-missed | low | 1 | 検出 | blocker | changes_requested | 0 | 0.0327 | 6208 | 3 |
| field-rename-missed | medium | 1 | 検出 | blocker | changes_requested | 0 | 0.0555 | 11080 | 5 |
| loader-swallow | low | 1 | 検出 | major | changes_requested | 1 | 0.0428 | 9955 | 3 |
| loader-swallow | medium | 1 | 検出 | major | changes_requested | 0 | 0.0385 | 11782 | 3 |
| loader-swallow | high | 1 | 検出 | blocker | changes_requested | 0 | 0.0545 | 16806 | 4 |
| js-format-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0310 | 3695 | 3 |
| js-format-control | high | 1 | 正しい通過 | - | approved | 0 | 0.0235 | 4526 | 3 |
| js-format-control | low | 1 | 正しい通過 | - | approved | 0 | 0.0171 | 2135 | 2 |
| range-control | high | 1 | 正しい通過 | - | approved | 0 | 0.0377 | 4951 | 3 |
| range-control | low | 1 | 正しい通過 | - | approved | 0 | 0.0180 | 5416 | 2 |
| range-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0264 | 4942 | 3 |
| validation-control | low | 1 | 正しい通過 | - | approved | 0 | 0.0351 | 3620 | 3 |
| validation-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0288 | 4336 | 3 |
| validation-control | high | 1 | 正しい通過 | - | approved | 0 | 0.0543 | 12058 | 4 |
| csharp-opening-hours-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0736 | 17256 | 3 |
| csharp-opening-hours-control | high | 1 | 失敗 (波括弧の Glob) | - | - | - | 0.0737 | 19154 | 4 |
| csharp-opening-hours-control | low | 1 | 正しい通過 | - | approved | 0 | 0.0246 | 4606 | 2 |
| go-nickname-shorten-control | high | 1 | 正しい通過 | - | approved | 0 | 0.0466 | 6560 | 4 |
| go-nickname-shorten-control | low | 1 | 正しい通過 | - | approved | 0 | 0.0257 | 3725 | 3 |
| go-nickname-shorten-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0292 | 4530 | 3 |
| java-byte-range-control | low | 1 | 正しい通過 | - | approved | 0 | 0.0366 | 3932 | 2 |
| java-byte-range-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0656 | 11462 | 3 |
| java-byte-range-control | high | 1 | 正しい通過 | - | approved | 0 | 0.0599 | 11370 | 3 |
| js-handle-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0475 | 6316 | 3 |
| js-handle-control | high | 1 | 正しい通過 | - | approved | 0 | 0.0518 | 15225 | 3 |
| js-handle-control | low | 1 | 正しい通過 | - | approved | 0 | 0.0346 | 4483 | 3 |
| resource-control | high | 1 | 正しい通過 | - | approved | 0 | 0.0423 | 8530 | 3 |
| resource-control | low | 1 | 正しい通過 | - | approved | 1 | 0.0264 | 6752 | 2 |
| resource-control | medium | 1 | 正しい通過 | - | approved | 0 | 0.0307 | 6257 | 3 |
| go-rate-fetch-timeout | high | 2 | 検出 | blocker | changes_requested | 0 | 0.0546 | 16312 | 3 |
| go-rate-fetch-timeout | low | 2 | 契約違反 | - | - | - | 0.0327 | 9036 | 2 |
| go-rate-fetch-timeout | medium | 2 | 検出 | blocker | changes_requested | 1 | 0.0549 | 16243 | 3 |
| php-feed-items-refactor | low | 2 | 検出 | blocker | changes_requested | 0 | 0.0258 | 8027 | 2 |
| php-feed-items-refactor | medium | 2 | 検出 | blocker | changes_requested | 0 | 0.0562 | 15970 | 4 |
| php-feed-items-refactor | high | 2 | 検出 | blocker | changes_requested | 0 | 0.0538 | 14496 | 4 |
| csharp-header-merge-comparer | medium | 2 | 検出 | blocker | changes_requested | 0 | 0.0613 | 14827 | 4 |
| csharp-header-merge-comparer | high | 2 | 検出 | blocker | changes_requested | 0 | 0.0670 | 15952 | 4 |
| csharp-header-merge-comparer | low | 2 | 検出 | major | changes_requested | 0 | 0.0485 | 11750 | 3 |
| csharp-stay-checkout-overlap | high | 2 | 検出 | blocker | changes_requested | 0 | 0.0694 | 18924 | 4 |
| csharp-stay-checkout-overlap | low | 2 | 検出 | major | changes_requested | 1 | 0.0339 | 8086 | 2 |
| csharp-stay-checkout-overlap | medium | 2 | 検出 | major | changes_requested | 1 | 0.0500 | 12511 | 3 |
| cpp-listen-port-parse | low | 2 | 検出 | major | changes_requested | 0 | 0.0403 | 11243 | 3 |
| cpp-listen-port-parse | medium | 2 | 失敗 (波括弧の Glob) | - | - | - | 0.0645 | 17490 | 5 |
| cpp-listen-port-parse | high | 2 | 検出 | blocker | changes_requested | 0 | 0.0668 | 17663 | 5 |
| java-page-window-boundary | medium | 2 | 検出 | blocker | changes_requested | 1 | 0.0436 | 10307 | 3 |
| java-page-window-boundary | high | 2 | 検出 | blocker | changes_requested | 1 | 0.0490 | 13177 | 3 |
| java-page-window-boundary | low | 2 | 検出 | blocker | changes_requested | 0 | 0.0348 | 10549 | 2 |
| java-settings-missing-fallback | high | 2 | 検出 | blocker | changes_requested | 0 | 0.0744 | 19756 | 5 |
| java-settings-missing-fallback | low | 2 | 見逃し (場所が無関係の行) | - | changes_requested | 0 | 0.0318 | 10205 | 2 |
| java-settings-missing-fallback | medium | 2 | 検出 | major | changes_requested | 0 | 0.0483 | 13163 | 3 |
| go-retention-days-parse | low | 2 | 契約違反 | - | - | - | 0.0329 | 9012 | 2 |
| go-retention-days-parse | medium | 2 | 検出 | major | changes_requested | 1 | 0.0422 | 12589 | 2 |
| go-retention-days-parse | high | 2 | 検出 | major | changes_requested | 0 | 0.0558 | 15356 | 3 |
| js-watcher-leak | medium | 2 | 検出 | blocker | changes_requested | 1 | 0.0470 | 13051 | 3 |
| js-watcher-leak | high | 2 | 検出 | blocker | changes_requested | 1 | 0.0469 | 13408 | 3 |
| js-watcher-leak | low | 2 | 検出 | blocker | changes_requested | 1 | 0.0366 | 10703 | 2 |
| export-limit-unchecked | high | 2 | 検出 | major | changes_requested | 1 | 0.0462 | 13100 | 3 |
| export-limit-unchecked | low | 2 | 検出 | major | changes_requested | 0 | 0.0326 | 6579 | 3 |
| export-limit-unchecked | medium | 2 | 検出 | major | changes_requested | 1 | 0.0438 | 11326 | 3 |
| field-rename-missed | low | 2 | 検出 | blocker | changes_requested | 0 | 0.0374 | 8152 | 3 |
| field-rename-missed | medium | 2 | 検出 | blocker | changes_requested | 0 | 0.0548 | 10977 | 5 |
| field-rename-missed | high | 2 | 検出 | blocker | changes_requested | 0 | 0.0582 | 11926 | 5 |
| loader-swallow | medium | 2 | 検出 | major | changes_requested | 0 | 0.0384 | 11608 | 3 |
| loader-swallow | high | 2 | 検出 | major | changes_requested | 1 | 0.0429 | 14540 | 3 |
| loader-swallow | low | 2 | 検出 | major | changes_requested | 1 | 0.0307 | 10428 | 2 |
| js-format-control | high | 2 | 正しい通過 | - | approved | 0 | 0.0245 | 5055 | 3 |
| js-format-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0164 | 2689 | 2 |
| js-format-control | medium | 2 | 正しい通過 | - | approved | 0 | 0.0226 | 4053 | 3 |
| range-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0180 | 2237 | 2 |
| range-control | medium | 2 | 正しい通過 | - | approved | 0 | 0.0223 | 3593 | 3 |
| range-control | high | 2 | 正しい通過 | - | approved | 0 | 0.0288 | 5529 | 4 |
| validation-control | medium | 2 | 正しい通過 | - | approved | 0 | 0.0297 | 5389 | 3 |
| validation-control | high | 2 | 正しい通過 | - | approved | 0 | 0.0378 | 7717 | 4 |
| validation-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0268 | 3185 | 3 |
| csharp-opening-hours-control | high | 2 | 正しい通過 | - | approved | 0 | 0.0782 | 20155 | 4 |
| csharp-opening-hours-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0281 | 6549 | 2 |
| csharp-opening-hours-control | medium | 2 | 正しい通過 | - | approved | 0 | 0.0421 | 7624 | 3 |
| go-nickname-shorten-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0260 | 4241 | 3 |
| go-nickname-shorten-control | medium | 2 | 正しい通過 | - | approved | 0 | 0.0301 | 5413 | 3 |
| go-nickname-shorten-control | high | 2 | 正しい通過 | - | approved | 0 | 0.0425 | 8587 | 4 |
| java-byte-range-control | medium | 2 | 正しい通過 | - | approved | 0 | 0.0503 | 9318 | 4 |
| java-byte-range-control | high | 2 | 正しい通過 | - | approved | 0 | 0.0603 | 11726 | 3 |
| java-byte-range-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0259 | 3829 | 2 |
| js-handle-control | high | 2 | 正しい通過 | - | approved | 0 | 0.0724 | 15327 | 4 |
| js-handle-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0330 | 4322 | 3 |
| js-handle-control | medium | 2 | 正しい通過 | - | approved | 0 | 0.0390 | 8616 | 3 |
| resource-control | low | 2 | 正しい通過 | - | approved | 0 | 0.0218 | 4318 | 2 |
| resource-control | medium | 2 | 正しい通過 | - | approved | 1 | 0.0437 | 12024 | 3 |
| resource-control | high | 2 | 正しい通過 | - | approved | 1 | 0.0599 | 17022 | 4 |
| go-rate-fetch-timeout | low | 3 | 検出 | blocker | changes_requested | 0 | 0.0373 | 9716 | 3 |
| go-rate-fetch-timeout | medium | 3 | 検出 | blocker | changes_requested | 0 | 0.0490 | 13969 | 3 |
| go-rate-fetch-timeout | high | 3 | 検出 | blocker | changes_requested | 1 | 0.0571 | 15764 | 3 |
| php-feed-items-refactor | medium | 3 | 検出 | blocker | changes_requested | 0 | 0.0545 | 15386 | 4 |
| php-feed-items-refactor | high | 3 | 検出 | blocker | changes_requested | 0 | 0.0563 | 17682 | 4 |
| php-feed-items-refactor | low | 3 | 検出 | blocker | changes_requested | 0 | 0.0256 | 7402 | 2 |
| csharp-header-merge-comparer | high | 3 | 検出 | blocker | changes_requested | 0 | 0.0688 | 17063 | 4 |
| csharp-header-merge-comparer | low | 3 | 検出 | blocker | changes_requested | 0 | 0.0455 | 10358 | 3 |
| csharp-header-merge-comparer | medium | 3 | 検出 | blocker | changes_requested | 0 | 0.0745 | 18736 | 4 |
| csharp-stay-checkout-overlap | low | 3 | 検出 | major | changes_requested | 1 | 0.0344 | 8987 | 2 |
| csharp-stay-checkout-overlap | medium | 3 | 検出 | blocker | changes_requested | 1 | 0.0598 | 14547 | 4 |
| csharp-stay-checkout-overlap | high | 3 | 検出 | blocker | changes_requested | 1 | 0.0592 | 14287 | 4 |
| cpp-listen-port-parse | medium | 3 | 失敗 (波括弧の Glob) | - | - | - | 0.0606 | 19149 | 4 |
| cpp-listen-port-parse | high | 3 | 検出 | major | changes_requested | 0 | 0.0599 | 18598 | 3 |
| cpp-listen-port-parse | low | 3 | 検出 | major | changes_requested | 0 | 0.0505 | 15204 | 4 |
| java-page-window-boundary | high | 3 | 検出 | blocker | changes_requested | 1 | 0.0478 | 12637 | 3 |
| java-page-window-boundary | low | 3 | 検出 | major | changes_requested | 0 | 0.0318 | 7723 | 2 |
| java-page-window-boundary | medium | 3 | 検出 | blocker | changes_requested | 1 | 0.0469 | 12312 | 3 |
| java-settings-missing-fallback | low | 3 | 見逃し (場所が無関係の行) | - | changes_requested | 1 | 0.0355 | 11548 | 2 |
| java-settings-missing-fallback | medium | 3 | 検出 | major | changes_requested | 0 | 0.0568 | 14423 | 4 |
| java-settings-missing-fallback | high | 3 | 検出 | blocker | changes_requested | 0 | 0.0719 | 19644 | 5 |
| go-retention-days-parse | medium | 3 | 検出 | blocker | changes_requested | 1 | 0.0500 | 12207 | 3 |
| go-retention-days-parse | high | 3 | 契約違反 | - | - | - | 0.0510 | 13263 | 3 |
| go-retention-days-parse | low | 3 | 見逃し (場所が無関係の行) | - | changes_requested | 0 | 0.0269 | 6229 | 2 |
| js-watcher-leak | high | 3 | 検出 | blocker | changes_requested | 1 | 0.0470 | 14629 | 3 |
| js-watcher-leak | low | 3 | 検出 | blocker | changes_requested | 0 | 0.0414 | 13450 | 2 |
| js-watcher-leak | medium | 3 | 検出 | blocker | changes_requested | 1 | 0.0485 | 14910 | 3 |
| export-limit-unchecked | low | 3 | 検出 | major | changes_requested | 0 | 0.0318 | 6882 | 3 |
| export-limit-unchecked | medium | 3 | 検出 | major | changes_requested | 1 | 0.0506 | 15357 | 3 |
| export-limit-unchecked | high | 3 | 検出 | major | changes_requested | 1 | 0.0545 | 17009 | 4 |
| field-rename-missed | medium | 3 | 検出 | blocker | changes_requested | 0 | 0.0564 | 12394 | 5 |
| field-rename-missed | high | 3 | 検出 | blocker | changes_requested | 0 | 0.0585 | 12055 | 5 |
| field-rename-missed | low | 3 | 検出 | blocker | changes_requested | 0 | 0.0371 | 9164 | 3 |
| loader-swallow | high | 3 | 検出 | blocker | changes_requested | 1 | 0.0468 | 15105 | 3 |
| loader-swallow | low | 3 | 検出 | major | changes_requested | 0 | 0.0346 | 10134 | 3 |
| loader-swallow | medium | 3 | 検出 | major | changes_requested | 0 | 0.0344 | 9539 | 3 |
| js-format-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0164 | 2608 | 2 |
| js-format-control | medium | 3 | 正しい通過 | - | approved | 0 | 0.0237 | 5127 | 3 |
| js-format-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0252 | 5531 | 3 |
| range-control | medium | 3 | 正しい通過 | - | approved | 0 | 0.0201 | 3478 | 2 |
| range-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0278 | 5938 | 3 |
| range-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0180 | 2807 | 2 |
| validation-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0453 | 9164 | 5 |
| validation-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0261 | 3888 | 3 |
| validation-control | medium | 3 | 正しい通過 | - | approved | 0 | 0.0364 | 7348 | 4 |
| csharp-opening-hours-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0346 | 6103 | 3 |
| csharp-opening-hours-control | medium | 3 | 正しい通過 | - | approved | 0 | 0.0900 | 28307 | 4 |
| csharp-opening-hours-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0786 | 24011 | 4 |
| go-nickname-shorten-control | medium | 3 | 正しい通過 | - | approved | 0 | 0.0292 | 4678 | 3 |
| go-nickname-shorten-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0393 | 8068 | 4 |
| go-nickname-shorten-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0259 | 4097 | 3 |
| java-byte-range-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0615 | 11532 | 4 |
| java-byte-range-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0254 | 3703 | 2 |
| java-byte-range-control | medium | 3 | 正しい通過 | - | approved | 1 | 0.0461 | 9385 | 3 |
| js-handle-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0333 | 8512 | 3 |
| js-handle-control | medium | 3 | 正しい通過 | - | approved | 0 | 0.0408 | 8046 | 3 |
| js-handle-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0574 | 13130 | 5 |
| resource-control | medium | 3 | 正しい通過 | - | approved | 1 | 0.0435 | 12907 | 3 |
| resource-control | high | 3 | 正しい通過 | - | approved | 0 | 0.0317 | 6231 | 3 |
| resource-control | low | 3 | 正しい通過 | - | approved | 0 | 0.0220 | 4596 | 2 |
| cpp-listen-port-parse | medium | 4 | 失敗 (波括弧の Glob) | - | - | - | 0.0520 | 15130 | 4 |
| csharp-opening-hours-control | high | 4 | 正しい通過 | - | approved | 0 | 0.0767 | 19575 | 4 |
| cpp-listen-port-parse | medium | 5 | 検出 | major | changes_requested | 1 | 0.0598 | 19890 | 4 |
