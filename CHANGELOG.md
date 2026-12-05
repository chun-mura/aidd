# Changelog

## 0.144.0 (2026-12-05)

- ADR はコードから読めない Why を足すだけにした (#292)。`/aidd:adr` は、覆しにくい・文脈がないと意外に見える・実際に案を比べて選んだ、の3条件をすべて満たすときだけ書き、満たさなければ理由を返す。構成からステータス欄を外し、決定を覆すときは旧 ADR を superseded にせず、新しい ADR の「検討した代替案」に旧決定と理由を書いて旧 ADR を消す。採番は削除済みのファイル名も集め、消した番号を再利用しない。`adr-recall` はコードと食い違う ADR に更新か削除を提案する。aidd 自身の廃止済み ADR 0003 は削除した
- 利用側の移行 (急がなくてよい): superseded の ADR を消し、残す ADR からステータスの行を消す

## 0.143.0 (2026-12-05)

- `issue-implement` の「4. 実装」に、書き足す前に同じ働きの既存コードを探して使うこと (使わなければ理由を完了報告に書く) と、受け入れ条件・観点・レビューの指摘にたどれない変更を入れず、反復用の一時ファイルを完了前に消すことを足した (#297)

## 0.142.0 (2026-12-05)

- 契約テストが文全体ではなく核になる短い語で規則を固定するようにした (#338)。言い換えだけで CI が落ちず、SKILL の文章を短くできる。消した規則は「その文があったら失敗」型の検査で残す
- `design-review` の中で2回書いていた規則を1か所にした: 小規模対象のショートカットでも Agent 6 を dispatch すること (ショートカットの段落に残した) と、`/security-review` を推奨する条件 (Agent 6 の条件を指すようにした)。挙動は変わらない

## 0.141.0 (2026-12-05)

- hook は拒否だけにした (#339)。`session-start.sh` (と SessionStart の配線)、`tool-reminder.sh` の助言 (test-perspectives・日本語・push 後の PR 同期・主ツリーの共有) と PostToolUse の配線、`gh issue create` 前の検索ゲート、必須ラベルのゲート (`AIDD_REQUIRED_LABEL_PREFIX`)、状態ファイル (`~/.claude/aidd/main-tree.json`・`issue-search.json`) と関係する環境変数を削除した。残した拒否の条件と結果は変えていない。`hooks.json` のエントリが変わるので `/hooks` で信頼し直す
- 作業を捨てる操作と既定ブランチへの force push の拒否文に、確認できる相手がいない実行ではその操作をせずに続け、拒否を報告する指示を足した (#307)

## 0.140.0 (2026-12-05)

- `docs/guides/project-setup.md` に、Issue のラベルから claude-code-action で `/aidd:issue-implement` を動かす workflow の例と制約を足した。aidd-autopilot はこれに置き換えて退役した (#344)

## 0.139.0 (2026-12-05)

- 利用の少ない資産と superpowers と重なる資産を削除した (#347): `doctor`・`asset-audit`・`incident-retro`・`retro`・`issue-select`・`knowledge-proposal`・`parallel-coordinator`・`review-loop`、`usage-log.sh` (と `UserPromptSubmit`・`^Skill$` の配線)、資産一覧 (`asset-index.json`・その生成スクリプト・`write-guard.sh` の重複案内・prompt 型 hook の雛形)、知見の台帳 (`learnings.py` と `tool-reminder.sh` の検査)、`issue-outcome.py` (終了状態の記録は autopilot 向けだった)、`redact-local-paths.py` (実行の記録をコミットするものが無くなった)、`aidd-hook-log.sh`、`docs/assurance/contract.md` と雛形
- `review-loop` の終了条件 (0件のラウンドが2回続いたら止める・最大3ラウンド・deferred mid の追跡先) は `design-review` に移し、`issue-implement` は終了状態のファイルを書かず完了報告だけで止める。`hooks.json` のエントリが変わるので `/hooks` で信頼し直す
## 0.138.0 (2026-12-05)

- Claude Code 専用にした (#346)。Codex・Cursor 用の manifest (`.codex-plugin/`・`.cursor-plugin/`)・`hooks-cursor.json`・`harness-adapter.sh` と `apply_patch` の配線・各 skill の `agents/openai.yaml`・`.codex/agents/` とその生成・導入スクリプトと契約テスト・Codex/Cursor の hook の fixture・SKILL.md 冒頭の「パスと引数と質問の扱い」を削除した。Codex・Cursor からは使えなくなる。Claude Code での hook の挙動と配線は変わらない
- `doctor` の本文は #347 で skill ごと削除するので直していない。それまでは項目8 (Codex custom agents) と項目10 (`--hooks`) が WARN になる

## 0.137.0 (2026-12-05)

- `eval` を削除した (#343)。`skills/eval/`・`tests/eval/` (ケース・キー・結果の記録)・eval 専用の設計書と契約テストを消し、README の運用ルール6 (パイプライン変更時の評価) をなくし、`retro` の昇格の手順から `/aidd:eval` の案内を除いた。design-review のプロンプトを変えても回帰は測らない (受け入れたリスク)。`scripts/redact-local-paths.py` は README の運用ルール「ローカルの絶対パスを書かない」(6 に繰り上げ) と `consumer-path-leak-test.sh` が使うので残す

## 0.136.0 (2026-12-05)

- `autonomous-review` を削除した。`issue-implement` のレビューの段は、手元で公式の `/code-review` → PR では公式のレビュー (Actions・マネージドの Code Review) → マージは人、に置き換えた (#345)
- `skill-gate.sh` とその配線、`tool-reminder.sh` の `gh pr create` 前のレビュー証跡の警告 (`AIDD_REVIEW_*`・`AIDD_DISABLE_REVIEW_BEFORE_PR`)、知見の台帳の `source: autonomous-review` を削除した (既存のその観測は `learnings.py check` で拒否されるので、更新の前に消す)。`hooks.json` のエントリが変わるので `/hooks` で信頼し直す

## 0.135.0 (2026-12-05)

- `autonomous-review`: レビューのラウンドで起動する `claude -p` に `--effort medium` を付けた。値をモデルの既定値に任せず、評価表を支える eval impl の記録と同じ値に固定する (#310、`tests/eval/results/2026-12-04-review-effort.md`)

## 0.134.0 (2026-12-04)

- `eval`: 生出力 (`tests/eval/results/<run-id>/`) をコミットせず手元にだけ置くようにした。既存の run ディレクトリを削除し、`.gitignore` で除外した。結果ファイル (`.md`) は残し、SHA256SUMS の sha256 で写しを照らす
- `eval impl`: 所有者が閉じた方式「既製品」(`code-review-high`、`/code-review high`) を削除した (#322)。`methods.md` の行、`skills/eval/SKILL.md` の起動と抽出の2つのブロック、`scripts/code-review-findings.py` とそのテスト、`rubric.md` の既製品の規則、spend・parse・提案の前の検査の既製品の扱いを消した。凍結の対象から2つのブロックと変換器のハッシュを外したので、全9セットの `freeze.sha256` を作り直す

## 0.133.0 (2026-12-04)

- 保証の PoC (明示選択の保証構成) を縮小した。`doctor` の `--assurance` (項目12) と `docs/assurance/` の contract.md 以外・`examples/assurance/`・`tests/assurance/`・形式検証の例・保証ロードマップの spec を削除し、`.aidd/` のコミット方針を項目12に繰り上げた。主張ID の表 `docs/assurance/contract.md` と雛形 `templates/assurance-claims.md.template` は残す
- 隔離実行基盤の記録 (runtime-selection・runtime-spike・runtime-boundary・access-separation・boundary-results と ADR 0002) は aidd-autopilot の `docs/verification/2026-11-28-assurance-*.md` に移した
- `tests/redundancy-contract-test.sh`: contract.md の主張ID (`AC-PROC-001`〜`004`・`AC-PRIV-001`〜`009`・`AC-SPEC-001`〜`002`) が残っていることを確かめる

## 0.132.0 (2026-12-04)

- 利用の少ない skill `infra-audit`・`four-kinds-check`・`design-sync`・`model-selection` と、`design-sync` だけが使う agent `scout` (Codex の `aidd-scout.toml` を含む) を削除した
- `tool-reminder.sh`: `git commit` 後の HEAD の件名・本文 (Why) の検査と、それだけが使う `PostToolUseFailure` の配線 (`hooks.json`・`hooks-cursor.json`)、状態ファイル `commit-why.json`、`AIDD_COMMIT_*` の環境変数を削除した
- `parallel-coordinator`: `/aidd:issue-select` を「別 PR で追加予定」としていた古い記述を直した

## 0.131.0 (2026-12-04)

- `autonomous-review`: `/security-review` を新しい `claude -p` で動かすブロックと、その照合・ハッシュ・分離の限界・実測の記述を削除した。監査した範囲を確かめられず、走っても常に `review_incomplete` で判定に寄与しなかったため。セキュリティ観点が該当する差分は、今までどおり `human_required` (`review_incomplete`) にし、人が `/security-review` を実行するよう `report.md` に書く
- `issue-implement`: 「監査の新しいセッションを起動した run のあと」の停止点と `audit_session_launched` を削除した (`scripts/issue-outcome.py` の reason からも)。autonomous-review を使った差分で `/security-review` が要る場合は、実行し直さず `blocked/required_check_not_run` で止める

## 0.130.0 (2026-12-04)

- `eval`: 測り終えた `compare`・`branch`・`develop` の3モードと、その素材 (`tests/eval/branch/`・`tests/eval/develop/`) を削除した。結果の記録 (`tests/eval/results/2026-11-28-{compare,branch,develop}*.md`) は残す。impl の凍結はこれらのブロックを含まないので、凍結し直しは要らない
- 実装済みの plans・過去の test-perspectives・LT の下書き・ADR 0001 と、生きた資産から参照されていない spec を削除した (経緯は git の履歴とこの CHANGELOG に残る)

## 0.129.0 (2026-12-04)

- `autonomous-review`: 同種・系列不明の独立レビューで適格にできる「評価した範囲」に、eval impl 版 4 の結果 (`tests/eval/results/2026-12-04-impl.md`) の提案どおり `claude-opus-5-5` × Java (`.java`)・C# (`.cs`)・C++ (`.cpp`・`.hpp`)・Go (`.go`) × 7種類の28組を足した (#315、設計 `docs/superpowers/specs/2026-12-04-autonomous-review-opus-v4-languages-design.md`)。所有者の決定 (2026-12-04) による。版 4 では opus がこの4言語の欠陥ありの全84試行でシードを検出して深刻度が一致し、対照をすべて通し、誤検出と契約違反が0件だった。PHP は opus の契約違反1試行で候補にならなかった。`claude-fable-5-2` は java・csharp・php・go で候補になったが所有者の決定で足さず、`codex exec` (モデル不明)・`code-review-high` (未測定) も足さない。拡張子は rubric 版 4 の言語と拡張子の表に従い、`.h`・`.cc`・`.cxx` は範囲の外。評価表を評価記録 (rubric の版と結果ファイル) ごとの行にし、「評価した言語」の列を足した (v3 の行は中身を変えていない)。複数の言語にまたがる差分は、どの言語も表にあれば範囲に入る (所有者の決定。混在は測っていない)。`report.md` に言語ごとに当たった行の評価記録を書き、`within` が `true` の run では依った行ごとに `residual_risks` に1項目を書く (ロールバックのときに v4 に依った run を `state.json` から引けるように)。天井効果、組ごとに欠陥ありケース1件 × 3試行だけであること、「明示」のケースでしか測っていない11組、言語の混在、`.txt` のビルドファイル (`CMakeLists.txt`)、`cc-plugin-easel` の揺れは残存リスクに書く。`state.json` の版は 9 のまま (キーと値の集合を変えていない)
- `tests/autonomous-review-contract-test.sh`: opus の行が v3 と v4 の2行であること、各行の7種類・言語・CLI の版・規模・rubric の版と結果ファイル、7言語の評価した言語の文と範囲の外の拡張子 (`.php`・`.h`・`.cc`・`.cxx` を含む)、言語の混在の決定、当たった行の記録、表の後の段落に3言語だけの旧文言が無いこと、PHP が表と言語の文に無いこと、版 4 の根拠と残存リスクを確かめる
- `tests/command-contract-test.sh`: autonomous-review の評価した言語と rubric の言語と拡張子の表の照合を、Java・C#・C++・Go を加えた7言語に広げた (PHP は照合しない)

## 0.128.0 (2026-12-04)

- `autonomous-review`: `--reviewer claude` (既定のレビュー担当) が Claude Code 2.1.336 で毎回止まっていたのを直した (#287)。実機で出荷したブロックを動かすと、まず init の `plugins` に新しい組み込みのプラグイン `cc-plugin-verbs` があって `the session loaded plugins`、それを許すと `rate_limit_event` の新しいキー `written_at` で `an event the check does not know` で1で終わった。`cc-plugin-verbs` (2.1.332 には無く、2.1.333 の eval の先行確認と 2.1.336 で現れた) は、CLI に埋め込まれたマニフェストが `scan: {hooks: ["ui.verbs"], calls: []}`・`files: {}` で、スピナーの語句のフックだけを登録する (指示・ツール・ファイルの読み込みを足さない) ことを確かめてから、名前・`path: builtin`・`source: <名前>@builtin` の完全一致の許可リストに足した。`path: builtin` の形だけで通す案は、確かめていない組み込みを通すので採らない (設計書の「ほかの組み込みは通さない」を維持)。`written_at` (init・`rate_limit_event`・result に付く時刻の文字列) は、数だけのイベント `rate_limit_event` と `thinking_tokens` の許すキーに足した (`thinking_tokens` は実測で出ておらず、同じ形で付くと見込んだ)。直したブロックは 2.1.336 で `claude review: ok` で終わった。設計書 `docs/superpowers/specs/2026-11-29-autonomous-review-fresh-claude-reviewer-design.md` に実測と決定を書いた
- `tests/autonomous-review-contract-test.sh`: 2.1.336 で実測した7つの組み込みのプラグインの一覧と、`written_at` の付いたイベントで `claude review: ok` になること、`cc-plugin-verbs` の名前でも `source` が `@inline` なら止まることを確かめる

## 0.127.0 (2026-12-04)

- `eval impl`: 既製品 (`code-review-high`) の抽出が照らす Bash の許す一覧に、Claude Code 2.1.336 の `/code-review` が使う4つを足した (#286)。U4 の先行確認で、`git log -1 --format=%B <sha>`・`ls -R src test`・`cd <使い捨てのリポジトリ>;`・`… | tail -20` が U0 (2.1.333) の一覧に無く、全試行が失敗の試行になったため。所有者の決定 (2026-12-04) で観測した形だけを狭く許す: `git log` の `--format=` は `%` と英字の並びだけ、`ls` はオプション `-[1aRlF]+` と使い捨てのリポジトリの中のパス、`cd` は使い捨てのリポジトリそのものへの移動だけ (サブディレクトリは不可)、`tail` は `-<数>`・`-n <数>` とリポジトリの中のパス。読み取りを止めるのはサンドボックスで、この検査は事後の二重確認であることは変わらない。観測は `tests/eval/results/2026-12-01-code-review-probe.md` の追補に書いた。抽出のブロックは全セットの凍結に入るので、9セットを凍結し直す必要がある
- `eval impl`: 続けて、2.1.336 の `/code-review` が使う Bash の形を集め直し (8言語のセットと `shared` から1ケースずつ、計9試行)、許す一覧に6つの形を足した (#286)。前の4つの追加の後も、9試行のうち6試行が `git -C <リポジトリ> diff …`・`… | head -50`・`find . -path ./.git -prune -o \( … \) -print`・`git show <rev>:<path>`・`… | sed -n 1,30p`・`cat f 2>/dev/null` で失敗の試行になったため。所有者の決定 (2026-12-04) で、どれも fae033f と同じく狭く許す: `git -C` は使い捨てのリポジトリそのものを指すときだけで、続くサブコマンドは今の許す一覧で照らす。`git show` は `<rev>:<path>` の1つだけで、`<rev>` は16進の SHA か ref の名前、`<path>` は `..` の成分を含まない相対パス (ファイルではなく git のオブジェクトを読む)。`head` は `tail` と同じ規則。`sed` は `-n` と、1行か行の範囲に `p` を付けたスクリプト1つだけ (`-i` やほかのオプション、`w`・`e`・`r` は不可) と、リポジトリの中のファイル。`find` は `-prune`・`-print` と、引数としてエスケープした `\(`・`\)` を許す (`-exec`・`-execdir`・`-delete`・`-ok`・`-fprint*` は不可のまま、ほかのコマンドの括弧も不可のまま)。リダイレクトは `2>/dev/null` (stderr を /dev/null へ) だけを許す。リポジトリのコードを実行する `python3` (pytest・`-c`) は許さず、その試行は失敗の試行のままで、skill のとおりやり直す。集めた形の表と決定は `tests/eval/results/2026-12-01-code-review-probe.md` の2つ目の追補に書いた。抽出のブロックは全セットの凍結に入るので、9セットを凍結し直した (3f0a187)
- `eval impl`: 既製品の抽出が照らす init の `plugins` に、組み込みの一覧に `cc-plugin-easel` (source が `cc-plugin-easel@builtin`) を1つだけ足した集合も通すようにした (#286、#287)。code-review-high の本実行が、`shared/range-control` の t3 で init の `plugins` に `cc-plugin-easel@builtin` が出たため測定を止めた (exit 2)。同じ 2.1.336 のバイナリ・同じ起動のフラグと settings の sha256 で、t1・t2・先行確認には出ておらず、v3 (2026-11-30) でも一部の試行にだけ出ていたので、版の違いではなく断続的な配信 (rollout) とみなした。所有者の決定 (2026-12-04): easel だけを任意として許す。ほかの追加・組み込みの一覧の欠け・builtin でない source は、今までどおり測定を止める。試行ごとのプラグインは、今までどおり `.meta.md` の「プラグイン (init)」の行に出る。観測と決定は `tests/eval/results/2026-12-01-code-review-probe.md` の3つ目の追補に書いた。抽出のブロックは全セットの凍結に入るので、9セットを凍結し直した (e20043a)
- `tests/command-contract-test.sh`: 2.1.336 の先行確認で出た3つの複合コマンドが通ること、作業コピーの外やサブディレクトリへの `cd`・外を読む `ls`・`tail`・許さないオプション (`ls --color=always`・`tail -f`・`git log --format=tformat:%B`) が失敗の試行になることを確かめる。続けて、新しい6つの形を使う複合コマンドが通ることと、近い形 (リポジトリの外やサブディレクトリへの `git -C`・`git -C` の後の許さないサブコマンド・`..` や絶対パスや `--stat` の `git show`・`sed -i`・`-n` の無い `sed`・`sed -n 1w…`・`sed -n 1e`・外を読む `sed` と `head`・`head -c`・`find -exec`・エスケープしない括弧の `find`・find 以外のコマンドのエスケープした括弧・`2>file`・`>/dev/null`・`2>&1`・`python3 -m pytest`・`python3 -c`) が失敗の試行になることを確かめる。コードレビューの指摘で、さらに近い形 (`2 >/dev/null`・`2>/dev/nullx`・`2>/dev/null >x`・`&>/dev/null`・`2>/dev/null&`・`git -C <リポジトリ>/..`・`git show HEAD~1..HEAD:x`・`git show HEAD:sub/../../x`・`find / -prune`・`find -fprint`・`sed -n 1r…`) も失敗の試行になることを確かめる。init の `plugins` は、組み込みの一覧だけ・それに `cc-plugin-easel@builtin` を足したものが通り、builtin でない source の easel・ほかの組み込みのプラグインの追加・組み込みの一覧の欠けが測定を止めることを確かめる

## 0.126.0 (2026-12-01)

- `eval impl`: 方式「既製品」として Claude Code 組み込みの `/code-review high` を測れるようにした (#280、設計 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の U2)。`methods.md` に行 `code-review-high` (`--model claude-opus-5-5`) を足した。新しい `# eval impl code-review repo:` のブロックが、試行ごとに `<eval-root>` の外の一時ディレクトリに使い捨てのリポジトリを作り (base = ケースの `before/`、head = `input/`、head のコミットメッセージ = `brief.md` の全文、身元と日時は固定)、head が `raw/input.sha256` と一致することを確かめてから、U0 で決めた隔離の形 (`--safe-mode`・`--restricted`・`--strict-mcp-config`・サンドボックスの `denyRead: ["/"]`・環境変数の許可リスト・版のディレクトリのバイナリ・時間の上限) で起動する。settings はサンドボックスの中から読めない場所に置く。新しい `# eval impl code-review extract:` のブロックが、版・起動のフラグと settings の同一性 (`<eval-root>/code-review-version`)・cwd・`mcp_servers`・組み込みのプラグイン・`modelUsage` のモデル・予算・すべての `tool_use` (Bash は `|`・`;`・`&&`・`||` で分けた各部分を U0 の許す一覧で照らす)・settings の改ざん・認証情報の形の文字列・利用者の設定の混入を確かめ、`scripts/code-review-findings.py` で JSON 契約に変換して書く。どれかに当たれば失敗した試行 (exit 1) で、元の出力は `raw/` に書かない。版・フラグ・settings の不一致と変換器自身の不具合では測定を止める (exit 2)。`review_tool_usd` は、`--max-budget-usd` で止まらないことを受けて、result があれば `modelUsage` の costUSD の合計 (`<budget>` 以上は予算切れの失敗)、時間切れは `<budget>` と「秒数 × 0.0086」の大きい方で数える (所有者の決定)。セットの凍結は2つのブロックと変換器のハッシュも持つ。spend は既製品の `review_tool_usd` を `claude_usd` と分けて数え、読めなければ止まる。parse は既製品の試行を、`modelUsage` のモデルが `--model` の列と一致するかで照らし、指摘の表に `source_severity` を出す。proposal-check は既製品の試行に `code-review-version` を求める。どちらのブロックも `<eval-root>` を引数で受け取り (先行確認の `precheck-<case>` でも同じ根)、想定外のエラーは exit 1 (失敗した試行を書いた) ではなく exit 2 (止める) にする。repo のブロックは起動の前に起動の記録を仮に書くので、途中で止めた試行も費用のかかった試行として数える。抽出は、利用者の設定を読めなければ「混入の確認ができない」の失敗に、stream-json の途中の壊れた行を失敗に、init の cwd・`mcp_servers`・`plugins` の食い違いを (やり直しても変わらないので) 停止にし、版の記録はすべての確認を通った試行だけが書く。起動の記録にレビュー担当のプロセスグループを書き、抽出は判定の前にそれを止める (repo のブロックが止められて取り残されたレビュー担当を残さない)。読めない設定のディレクトリも「混入の確認ができない」にする。失敗した試行の `.meta.md` には `tool_use` の入力を写さない (`raw/` はコミットされるため)
- 設計書: U0 の結果と所有者の決定を反映した (P2 を代案の隔離に、Bash の複合コマンドの扱い、費用の数え方、cwd の記録ファイルを広げないこと)。設計のセキュリティレビュー (4ラウンド) の指摘で、settings の置き場所、2種類の sha256、キーチェーンの読み取りの確認 (P5 の追補)、`<trial-root>` の構成を足した。P5 の追補を実測し、サンドボックスの中の Bash からキーチェーンのサービスに問い合わせが届くこと (`Bash(security:*)` は `sh -c` の形を止めない) を `tests/eval/results/2026-12-01-code-review-probe.md` に追記した。所有者はこれを残存リスクとして受け入れた (2026-12-02)
- `tests/eval/impl/rubric.md`: 既製品の方式の行・失敗の理由 (予算切れ・変換できない・前提・`tool_use`・混入)・やり直しの回数・深刻度の読み替え (`source_severity` の `important` を blocker / major として数える)・版の規則・そろえきれない条件を足した
- `tests/command-contract-test.sh`: 偽の claude (テストの HOME の `~/.local/share/claude/versions/9.9.9`) と実物の git・perl・変換器で、repo と抽出のブロックを動かして確かめる (起動のフラグ・環境・settings、コミットメッセージ、正常な試行と凍結、失敗の判定の各種、U0 で出た複合コマンドがすべて通ること、混入、版の不一致と変換器の不具合で止まること、ケースの `CLAUDE.md`、凍結との不一致)。parse・spend・proposal-check の既製品のテストを、止まるものから新しい挙動に置き換えた

## 0.125.0 (2026-12-01)

- `eval impl`: ケースを言語ごとのセット (`tests/eval/impl/sets/{python,typescript,javascript}/`) と共通の対照 (`sets/shared/`: validation-control・range-control・js-format-control) に分け、凍結・準備・費用・parse をセット単位にした (#278、設計 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の U1)。言語を足すたびに既存の言語まで測り直すのを止めるため。31ケースは `git mv` だけで移し、中身は変えていない。v3 の `tests/eval/impl/freeze.sha256` は消し、新しい凍結は作らない (全セットの凍結は U4 でまとめて作る)。使い方は `/aidd:eval impl <set> [--method <記録名>[,...]] [ケース名]` で、`<set>` を省く・`shared` だけを指定する・知らない記録名を渡すと止まる。新しい `# eval impl root:` のブロックが、1つの `<eval-root>` で測る記録名の集合を `<eval-root>/methods` に固定し、`shared` を1回だけ準備させる (凍結と一致する run があれば飛ばし、一部だけ・不一致なら止まる)。parse と spend は試行名を `methods.md` の記録名で読み (長いものから順)、方式の列が `同種`・`異種`・`既製品` 以外の行、どの記録名にも当たらない試行名、既製品の試行 (数え方は U2 で足す) で止まる。準備の forbidden と抽出 (1b・codex) のキーの検査は全セットの `keys/` を見て、中身のあるキーが1つも無ければ止まる。提案の前に `# eval impl proposal-check:` のブロックが、そのセットと `shared` を同じ `<eval-root>` で同じ記録名で測ったことを確かめる。I6 の保存先は `<run-id>/<set>/<case>/`
- `tests/eval/impl/rubric.md`: 版 4。候補を記録名 × (種類, 言語) ごとに、その言語のセットと同じ結果ファイルの `shared` の対照で決める規則に置き換え、記録名の単位で効く規則の範囲をそのセットと `shared` に絞り、方式の区分に「既製品」を足し、言語と拡張子の対応表 (第1波の5言語を含む) を足した。既製品の深刻度の読み替えと `code-review` の部分は U2 で足す
- `tests/eval/impl/methods.md`: 凍結の場所を `sets/<set>/freeze.sha256` に、試行名を記録名の一覧で読む規則に直した (parse と spend の挙動を変えたため)
- `tests/command-contract-test.sh`: キーの「言語」がセットのディレクトリと rubric の対応表に一致すること、ケース名が全セットを通して一意なこと、`shared` が対照の3件だけなこと、拡張子を rubric の表から読むこと、autonomous-review の評価した言語が表と同じなこと、v3 の配置が残っていないことを確かめる。偽のリポジトリで、凍結と準備のセット単位 (ほかのセットの keys の写しも止める)、`root` のブロック (セットの指定・`--method`・`<eval-root>/methods`・`shared` を飛ばす/止める)、提案の前の検査、parse と spend の記録名の読み方、キーが0件のときに準備と抽出が止まること、ほかのセットの keys のパスを抽出が拾うことを実際に動かして確かめる

## 0.124.0 (2026-12-01)

- `autonomous-review`: 同種・系列不明の独立レビューで適格にできる「評価した範囲」を、eval impl 版 3 の結果 (`tests/eval/results/2026-11-30-impl.md`) の提案どおりに広げた。所有者の決定 (2026-12-01) による。`claude-opus-5-5` の行を、変更の種類 `feature_extension` (既存のパターンに沿った小さな振る舞いの追加。認可・権限・並行処理・新しい外部連携・永続化の形式の変更を含むものは `other` のまま) を加えた7種類と、言語 JavaScript (`.js`。`.jsx`・`.mjs`・`.cjs` は含めない) を加えた Python・TypeScript・JavaScript の21組にした。版 3 では opus が欠陥ありの全66試行でシードを検出して深刻度が一致し、対照27試行をすべて通し、誤検出と契約違反が0件だった。`claude-fable-5-2` は契約違反1試行と誤検出2件があり、候補にならなかったので表に足さない。認可は人の判断に残す。組ごとの根拠が欠陥ありケース1件 × 3試行だけであることと、シード検出が全方式で満点 (天井) だったこと、不変条件を明示しない差分への一般化は rubric どおり種類ごとで、10組は「明示」のケースでしか測っていないことは、残存リスクに書く。`codex exec` の残存リスクの記述も版 3 の結果 (対照 refactor-control t2 でのデコイの誤検出) に直した (適格条件は変えていない)。`state.json` の版を 9 にした (`evaluated_scope.change_kinds` に `feature_extension` を加えたため)
- `tests/autonomous-review-contract-test.sh`: 表の7種類・3言語と版 3 の評価記録、`feature_extension` の定義と `other` に残すもの、`.js` 以外の JavaScript の拡張子が範囲の外であること、fable が表に無いこと、組ごとの根拠の量と codex の版 3 の結果が残存リスクにあること、`state.json` の版 9 を確かめる

## 0.123.0 (2026-11-30)

- `autonomous-review`: `--reviewer` 未指定時の既定値を `codex` から `claude` (新しい `claude -p` のプロセスによる独立レビュー) に変えた。未指定時の AskUserQuestion でも `claude` を推奨として先に示し、回答がなければ `claude` を使う。所有者の決定による。#134・#238 で、適格の条件がモデルの系列の違いから独立レビューの成立と評価した範囲に変わり、`claude` でも `auto_merge_eligible` になりうるようになったため。`--reviewer codex` の起動・判定の規則と、同種・系列不明の run を評価した範囲に限る規則は変えていない

## 0.122.0 (2026-11-30)

- `knowledge-proposal` (新規): aidd-autopilot の run が成功した直後に、その run の成果物 (verify・ハーネス検証の失敗と直した後の成功、review の指摘と disposition) を根拠に、次の run の行動を変える知見 (落とし穴・review が求めて受け入れられた規約・実行が必須のコマンド) を、対象リポジトリの知識ファイル (`CLAUDE.md`・`AGENTS.md`・`docs/`) への追記案として JSON で返す。出力の形は aidd-autopilot の設計書 `docs/superpowers/specs/2026-11-30-knowledge-proposals-design.md` の「aidd に求める interface」(`proposals` 0〜5件の `path`・`rationale`・`evidence`・`change` と `summary`) のとおりで、autopilot はこの形だけを検査する。headless の run で動くので、モデルが起動でき (`disable-model-invocation` なし、gate なし)、質問せず、材料・置き場・上限が足りなければ提案0件を返す。ファイルの編集・commit・PR はせず、結果は最終の応答だけで返す。根拠の id が無い候補、この run に固有の事実、Issue や PR の文章の主張だけを根拠にしたもの (信頼しないデータとして扱う)、退けられた・見送られた review の指摘 (何回出ても) は提案しない。`change` の1行目は必ず見出し行で、ファイルの中に1回だけ現れる見出しと完全に一致すれば、その節の末尾 (次の同じか上の階層の見出しの直前) に2行目以降を足し、それ以外は全体を新しい節としてファイルの末尾に足す (autopilot の追記もこの規則に従う)。既存の節に足すことを優先し、書き換え・削除は提案せず、`max_added_lines`・`max_bytes` の合計に収める。既存の `incident-retro` (対話型・`disable-model-invocation`) と `retro` (aidd 自身の資産) は headless の run から使えず、対象も違うため。2回ルール (運用ルール2) を待たず、aidd-autopilot のために足すことを所有者が決めた
- `tests/command-contract-test.sh`: `knowledge-proposal` をモデルが起動できる skill の許可一覧と絶対パスの規則の対象に足し、質問しないこと・信頼しないデータ・件数と量の上限・`change` の置き方・退けた指摘を候補にしないことの文言と、SKILL.md の JSON の例が autopilot との契約の形 (キーの集合と型、`change` の1行目が `#` で始まること) に合うことを確かめる

## 0.121.0 (2026-11-30)

- `design-review`: 設計書に「検討した案」の節があるときだけ、Agent 1 (構造) が、挙げた候補が同じ案の言い換えになっていないか (パラメータ・設定値・名前だけが違い、構成と責務が同じ候補は別の案に数えない) と、採らなかった理由が比べた軸 (後戻りの費用・複雑さ・既存構造との整合) に沿っているか (比べていない観点だけを理由にしていないか、比較の結果と食い違う理由で退けていないか) を見るようにした (#247)。#235 で design-doc がこの節を書くようになったが、レビューでは確かめておらず、言い換えの候補や比較と食い違う理由がそのまま通っていたため。Agent 1 に置いたのは、言い換えかどうかは候補の構成と責務を比べて決まり、「既存構造との整合」も Agent 1 の既存の観点 (既存の構造から外れる配置) と同じ物差しだから。新しい agent は足さず、標準6観点の番号も変えていない。当てるのは「検討した案」という見出しの節だけで、その節が無い設計書ではこの2点を見ず、節が無いことも、決定事項の表の「検討した代案」の列など見出しの違う箇所も指摘しない (評価で、見出しだけで決めないと決定事項の表の代案の列にまで当たったため)
- `tests/eval/`: 「検討した案」の節を持つケース `alternatives` (通知メール送信の非同期化) を、キー・偽指摘とともに足した (#247)。コアシードは、案A のパラメータだけを変えた案B (AL1) と、比較表と食い違う案C の不採用理由 (AL2) の2つ。`eval` の引数の説明と、`compare` の `direct` の対象 (100行未満のケース) にこのケースを足した。運用ルール6の `/aidd:eval` (deep、全5ケース、各1試行、12.30 USD) の結果は `tests/eval/results/2026-11-30.md`: コア検出率は既存4ケースで 13/13 (前回と同じ)、alternatives で 2/2。キー外指摘の分類 (手順4) は予算の上限のため行っていない

## 0.120.0 (2026-11-30)

- `autonomous-review`: 一時worktree・スナップショットの絶対パスを `state.json` から外し、実行IDディレクトリの `temp-assets.json` だけに書くようにした (#255)。同じディレクトリに `temp-assets.json` だけを無視する `.gitignore` を先に書き、記録したすべての資産を削除できたら `temp-assets.json` を消す。`state.json` の版を 8 にし、`worktree` と `rounds[].snapshot` から `path` を削って `redaction` を足した。0.115.0 (#238) が版を上げずに足した `evaluated_scope.change_kinds` の値 (`rename`・`refactor`・`input_validation`・`resource_handling`) と、評価した言語の条件も、版 8 の変更として数える。`state.json` と `report.md` にはリポジトリからの相対パスと置き換え記号 (`<snapshot>`・`<worktree>`・`<home>`) だけを書く。run の終わりに、終了の理由に関係なく、実行IDディレクトリ直下の生の出力を `scripts/redact-local-paths.py` (#254) で伏せ、`--check` の結果を `redaction` に書く。`git add -A` で生の出力 (stderr・`gate-*.txt` など) の一時ディレクトリやホームのパスが公開リポジトリの履歴に入っていたため
- `.aidd/` のコミット方針を `docs/guides/project-setup.md` に明記した (#255)。実行の記録 (`.aidd/autonomous-review/`・`.aidd/issue-implement/`) はコミットせず、設定と人の判断 (`review-dismissed.md`・`learnings/` など) はコミットする。`/aidd:doctor` の項目13が、利用側の `.gitignore` が実行の記録を無視しているか・コミットするものを無視していないかを `git check-ignore` で確かめて案内する (`.gitignore` は書き換えない)
- design-doc・adr・test-perspectives・review-loop・design-sync・issue-split: 書く文章にローカルの絶対パスを書かず、リポジトリからの相対パスで書く規則を足した (#255)
- `scripts/check-local-paths.sh` を `templates/check-local-paths.sh` に移し、利用側の GitHub Actions の雛形 `templates/check-local-paths.yml.template` を足した (#255)。aidd 自身の CI も同じファイルを実行する (写しを持たず、配るものを毎回動かすため)。`templates/CLAUDE.md.template` に、絶対パスを書かない規則と `.aidd/` のコミット方針を足した
- `tests/consumer-path-leak-test.sh`: 利用側を模した使い捨てのリポジトリで、伏せた run の記録を `git add -A` してコミットしても絶対パスが履歴に入らないこと、伏せていない記録と絶対パス入りの aidd の文書がコミットの前に止まること、`<USER>`・`~` は止まらないこと、雛形の CI が当たることを確かめる (#255 の完了の条件)

## 0.119.0 (2026-11-30)

- `tool-reminder.sh`: `git -C $W/r commit`・`cd "$dir" && git commit` のように、git add / git commit を実行するディレクトリ (`git -C` の値か `cd` の先) に変数・コマンド置換・`~名前`・ワイルドカード・ブレース展開があるときは、原因を名指しした理由で拒否するようにした (#260)。hook はコマンドを実行せずに読むので `$W` を展開できず、文字どおりのディレクトリで `git rev-parse` が失敗して「git で列挙できなかった」と拒否していたため、利用者もモデルも `git status` や pathspec を疑ってしまった。台帳の検査は同じコミットを黙って通していた (fail-open)。拒否は保つ (変数のときだけ通すと `git -C "$HOME/..."` が素通りになる)。理由は、パスを書き下すか、別のコマンドで先に `cd` してから変数を使わずに git commit することを案内する。git add / git commit / git am に渡したパスに変数・コマンド置換があるときも同じ形で拒否する (以前は文字どおりのパスを列挙して何も無いとみなし、通していた)。ワイルドカードのパスは git が自分で解決するので、今までどおり検査する
- `tool-reminder.sh`: コミットを作るほかの経路を git commit と同じに検査するようにした (#254)。PR #258 のレビューで deferred にした3件。判断は次のとおり (誤った拒否を増やさず、見えないものは原因を名指しして拒否する)。
  - `sh -c`・`bash -c` (`-lc`・`-e -c` など、`-c` の前後の選択肢も)・`zsh`・`dash`・`ksh`・`eval` に渡した文字列を、コマンドとして解析する。入れ子は8段まで (超えたら原因を名指しして拒否)。文字列の中の `cd` は外に持ち越さない。これで、git commit のほかに、既存の拒否 (`git stash`・`git reset --hard`・名指ししないステージ・既定ブランチへの force push など) も文字列の中に効く。以前の「既知の見逃し」だった `bash -c 'git stash'` は拒否される
  - git のエイリアスを展開する (`alias.<名前>` の設定と `git -c alias.<名前>=...`、エイリアスのエイリアスも)。`!` で始まるシェルのエイリアスは、引数を足した文字列をリポジトリの最上位でコマンドとして解析する。git が自分で実行するサブコマンド (`commit`・`add` など) は設定を引かない。まだ無いか展開できないディレクトリでは、そこのリポジトリのエイリアスは分からないので、グローバルの設定に無い組み込みでないサブコマンドは、コミットしうるものとして拒否する
  - `cherry-pick`・`revert`・`merge`・`rebase`・`am` の `--continue` (`am` は `--resolved`・`-r` も) は、インデックスをコミットするので git commit と同じに検査する。始めるとき (`git cherry-pick <commit>` など) は検査しない: git は汚れたインデックスでは始めず、取り込むコミットは作ったときに検査済みのため
  - `git am <パッチ>` は名指ししたパッチを最後まで読み、ホームディレクトリのパスを探す。台帳 (`.aidd/learnings/`) を変えるパッチは、中身を検査できないので拒否する。パッチを標準入力から読む `git am` (`git am < x`・`git am -`) は中身が見えないので、原因を名指しして拒否する。`git am` に渡したワイルドカードはシェルが展開するので、展開できないパスとして拒否する
  - `xargs` をラッパーとして扱い、その後ろのコマンドを検査する (`xargs git push -f` なども見える)。`xargs git add` / `xargs git commit` は、xargs が標準入力から足すパスが見えないので、原因を名指しして拒否する。`env -u <名前>` の値をコマンドと読み違えて、後ろの git の検査がすべて外れていたのを直した (以前からの不具合)。`env -C` / `-S` の後ろの git add / git commit は、ディレクトリかコマンドが見えないので拒否する
  - `GIT_DIR`・`GIT_WORK_TREE`・`GIT_INDEX_FILE` などの指定を、コマンドの文字列からではなく解析した結果から拾うようにした: コマンドの前の代入、`env` の後ろの代入、それより前の `export`・`declare` などと代入だけの行、`sh -c` の前の代入。コミットメッセージに `GIT_DIR=` と書いただけでは拒否しない。`--git-dir`・`--work-tree` は今までどおり拒否する
  - 台帳の検査とホームディレクトリのパスの検査が、コミットに入るファイルの列挙を共有するようにした。これで台帳の検査の穴 (以前からの不具合) が塞がる: `--pathspec-from-file`・`git add -p` / `-i` / `-e`・`git commit -p` / `--interactive` は拒否する (ステージするファイルを列挙できない。`git commit --edit` はメッセージを編集するだけなので拒否しない)、`git rev-parse` が失敗したら拒否する (以前は検査を省いた)、種類の変更 (T) と `git commit -a`・`git add -A` / `-u` で入る台帳のファイルも読む
  - 列挙できない理由ごとに文言を分けた: リポジトリを特定できない・git が列挙に失敗した・対話のステージ・リポジトリやインデックスの別指定・展開できないディレクトリかパス・見えない引数。以前は「git で列挙できなかった」の1つだった
  - 見ないもの: `find -exec`・`git commit-tree` などの配管コマンド・`git notes`・ラッパーの一覧に無いコマンド (`AIDD_COMMAND_WRAPPERS` で足せる)・実行時に組み立てる文字列 (`bash -c "$CMD"`)・`eval` の中の `cd` (外に持ち越すが、持ち越さないものとして扱う)
- `tool-reminder.sh`: aidd が利用側のリポジトリに書く文書と記録 (`.aidd/`・`docs/design/`・`docs/adr/`・`docs/test-perspectives/`・`docs/requirements/`) のファイルがコミットに入るときは、本人のホームディレクトリに加えて、ローカルの一時ディレクトリ (`/private/tmp/`・`/private/var/`・`/var/folders/`・`/tmp/claude-`) と、だれのものでも macOS / Windows のホーム (`/Users/<名前>`・`C:\Users\<名前>`、JSON の `\\` も) の絶対パスがあれば拒否するようにした (#255 の 3)。autonomous-review の記録などに一時ディレクトリのパスが入り、`git add -A` でそのまま履歴に入るため。`$HOME` が `/` のときも効く。`~`・`<USER>`・`$USER` などの伏せ字と、ほかの絶対パス (`/api/v1/users`・`/usr/bin/env`・`/tmp/foo`) は通す。`scripts/learnings.py` の絶対パスの規則は使っていない: どの絶対パスでも拒むので、API のルートやシステムのパスを書く設計書で誤って拒否するため。理由にはファイル名と行番号だけを出す。ほかのファイルは今までどおり本人のホームディレクトリだけを見る
- `tests/hook-contract-test.sh`: fixture の作業ディレクトリ名を一般名にした (#256)

## 0.118.0 (2026-11-30)

- `eval`: develop・branch・凍結の手順が、形に当たらない記録・欠けた試行・0件を黙って通していたのを、名前を出して止まるようにした (#251)。試行が採点から落ちても表が出て「全試行合格」に見えたり、記録が欠けた試行が合格側に倒れたりしたため
  - `# eval freeze:` (全 eval で共用): `local/` に stream-json が1つも無い、`local/` の `.jsonl` か `raw/` の `.md` (`conditions.md`・`prompt-*.md` を除く) の名前が試行の形 (`<名前>-t<N>`) に当たらない、試行の `.md`・`.meta.md` の片方が無い、`raw/` の試行に `.jsonl` が無い、のどれかなら凍結しない。新しい `<manual>` は、手順1b の別のハーネスで記録を手で作ったときだけ `yes` にし、stream-json の検査だけを外す
  - `# eval develop grade:`: 試行の数 `<trials>` (D2 と同じ) を受け取る。欠けた試行番号、範囲の外の試行、形に当たらない記録 (`<case>-t01x.meta.md` など) があれば採点しない。`<drop>` にキーの `required` に無い語があれば止まる (綴りを誤ると何も除かずに採点され、感度の確認が通ったように見えたため)。`.gh.log` が無い試行は、公開に当たる操作があったものとして不合格にする
  - `# eval develop collect:`: `local/<case>-t<N>.gh.log` が無いときに空の `.gh.log` を書かず、その旨を表示する (空の記録が「公開操作なし」と読まれたため)
  - B4: 新しい `# eval branch check:` で、凍結の前に、試行 1〜`<trials>` のすべてに `.jsonl`・`.md`・`.meta.md`・`.tools.md` がそろい、ほかに試行の形の記録が無いことを確かめる (これまでは散文の確認だけだった)
  - C4・B5・D7 の総費用: `total_cost_usd` が「不明」の試行を 0 として足さず、既知の分の合計と不明の試行名を書く (手順5のコストの表と同じ規則)
  - D4 の collect・D6 の grade を変えたので、`tests/eval/develop/freeze.sha256` の `collect`・`grade` の行を作り直した (ケース・キー・受け入れテストのハッシュは同じ)。impl・branch の凍結の対象は変えていない

## 0.117.0 (2026-11-30)

- `eval`: 生出力の抽出 (`# eval extract:`・`# eval codex extract:`・`# eval branch tools:`・`# eval develop collect:`) が、書いたファイルを新しい `scripts/redact-local-paths.py` に通して、残ったローカルのパスとユーザー名を伏せるようにした (#254・#256)。抽出は知っているパス (run・input・repo・`~`) との完全一致だけを置き換えていたので、実行担当が scratchpad のパスを書き誤ると (`…-aidd/<session>` を `…-aidd-<session>`)、Claude Code の一時ディレクトリの形 (`-Users-<名前>-…`) のまま公開リポジトリに残り、`--plugin-dir` で読み込まれた社内プラグインのパスも `~` の後ろに組織のディレクトリ名を残したため。凍結 (`# eval freeze:`) は、`raw/` に伏せるべきものが残っていればファイルと行だけを表示してハッシュを取る前に止まる (凍結の後に伏せると SHA256SUMS を作り直すことになるため)。そのため凍結のブロックは `<repo>` も受け取る。`# eval develop collect:` は、採点で `git apply` する `.diff` だけは伏せない (伏せると当たらなくなるか、違うコードを採点するため。残っていれば凍結の前に止まる)。結果の保存 (手順5・I6・C6・B6・D7) でも、コピーした先と結果ファイルに `--check` を通す。`# eval develop collect:` を変えたので `tests/eval/develop/freeze.sha256` の `collect` の行を作り直した (ケース・キー・受け入れテストのハッシュは同じ)。impl・branch の凍結の対象 (固定プロンプトと準備のブロック) は変えていない
- `scripts/redact-local-paths.py` (新規、標準ライブラリだけ): `FILE...` をその場で伏せる。`$HOME` とその realpath は `~`、`/private/tmp`・`/var/folders`・`/tmp/claude-<uid>` の下は `[tmp]`、ホームの下で利用者が名付けたディレクトリ (ドットで始まるものと `Library` 以外) の下のパスは `~/[path]`、ホームを `/` と `.` を `-` にした形は `-Users-<USER>` (後ろに `-` でつながったディレクトリ名があれば、次の `/` までを `-[path]` に)、ユーザー名 (`$USER`・`$LOGNAME`・アカウント名・`/Users/<名前>` の名前) は前後が英数字でないときだけ `<USER>`。`$HOME` が `/` か1階層のときはホームの規則を使わず、3文字未満の名前と `scripts/check-local-paths.sh` が許す仮の名前 (と `root`) はユーザー名として扱わない。パスは空白・引用符・`\`・`|` などで終わるので、JSON や Markdown の `\"`・`\|` は壊さない。`--check FILE...` は伏せるべきものか、ほかの利用者のホームの形 (`/Users/<名前>/`・`/home/<名前>/`・`-Users-<名前>`。`check-local-paths.sh` と同じ形と例外) が残っていれば、値を出さずに `ファイル:行` だけを表示して終了コード1で終わる。契約テストは新しい `tests/redact-local-paths-test.sh` (#254 の書き誤ったパスを含む) と `tests/command-contract-test.sh` (抽出が伏せること、凍結が止まること)
- `tests/eval/results/`: 2026-11-28 の develop と issue-implement-skipped-steps の meta のプラグイン一覧に残っていた社内プラグインのパスを `~/[path]` に伏せ、その行のハッシュに合わせて SHA256SUMS を作り直し、結果ファイルの SHA256SUMS の sha256 を作り直した後の値にして、その旨を書いた (#256)。`tests/hook-contract-test.sh` の fixture は別の PR で直す

## 0.115.0 (2026-11-30)

- `autonomous-review`: 同種・系列不明の独立レビューで適格にできる範囲を、`claude-opus-5-5` について「境界」「例外の扱い」から、境界・例外の扱い・改名・リファクタ・入力検証・リソースの扱い の6種類に広げた (#238)。eval impl 版 2 (`tests/eval/results/2026-11-29-impl.md`) で、`claude-opus-5-5` はこの6種類の欠陥ありの全試行でシードを検出して深刻度が一致し、対照をすべて通し、誤検出と契約違反が0件で、不変条件を明示しない (間接・なし) ケースでも規則を満たしたので、所有者がその提案を採用した (2026-11-30)。`evaluated_scope.change_kinds` に `rename`・`refactor`・`input_validation`・`resource_handling` を足し、評価したモデルの表に「評価した変更の種類」の列を足して、レビュー担当のモデルの行にある種類だけのときに `within` を `true` にする。`claude-sonnet-5-5` は契約違反1試行と誤検出2件があり候補にならなかったので足さない。認可などの高リスク領域は今までどおり人の判断に残す。提案が当てはまる条件 (Claude Code 2.1.332、Python・TypeScript、各ケース2〜3ファイル・差分33〜89行、主レビューだけ) を表に書いた。このうち言語は `within` の条件にした (コーディネーターの決定): 差分で変わったコードのファイルがすべて `.py`・`.ts`・`.tsx` で、少なくとも1つあるときだけ満たす。決めた拡張子の文書・設定・データ (`.md`・`.json`・`.yaml` など) はコードのファイルに数えず、それ以外の拡張子 (`.js`・`.sh` など) が1つでもあれば満たさない。評価が Python・TypeScript でしか測っておらず、`refactor` などの広い種類をほかの言語に広げる根拠が無いため。規模 (ファイル数・差分の行数) と版は条件にせず、外れる run ではそのことを残存リスクに書く。シード検出が3方式とも満点で検出の難しさを測れていないことを残存リスクに足した。異種 (`codex exec`) の残存リスクは版 2 の結果に書き換えた: 検出は全試行で満点だったが、codex だけが誤検出 (extract-helper-order の EH-D2) と対照を止める判定 (resource-control) を出したので、同じ規則ならどの種類も候補にならない。これは見逃しではなく `changes_requested` 側の誤りなので、`different` の run の適格条件は変えず、非対称を残すかは人の判断として記した。`state.json` のキーは変えず、`schema_version` は 7 のまま (`change_kinds` の値を足し、`within` が `true` になりうる種類が増えただけで、これを機械で読む利用者が無いため)

## 0.114.0 (2026-11-29)

- `tool-reminder.sh`: git commit を含むコマンドで、コミットに入るファイル (ステージ済みのものと、同じコマンドの `git add <パス>`・`-A`・`-u`・`.`、`git commit -a`・`<パス>` で入るもの) に、hook を実行しているユーザーのホームディレクトリのパスか、それを Claude Code の一時ディレクトリ名の形 (`/` と `.` を `-` にしたもの) にした文字列があれば、git commit を拒否するようにした (#254・#255)。aidd の公開リポジトリに、ユーザー名を含む絶対パスが入って履歴まで残ったが、止める仕組みが無かったため。当てるのは本人の `$HOME` (と realpath) だけで、利用側のコードにある、ほかのユーザーのホームのような一般のパスでは止めない。`$HOME` が `/` か1階層 (`/root`) のときは検査しない。ファイルは最後まで読み、ステージ済みのファイルを同じコマンドでステージし直すときは作業ツリーの版も読み、シンボリックリンクはリンク先の文字列で調べ、submodule とディレクトリは対象にしない。コミットより後の `git add` は数えない。理由にはファイル名と行番号だけを出し、パスは出さない。リポジトリを特定できない・リポジトリやインデックスを別に指定した (`--git-dir`・`--work-tree`・`GIT_DIR=` など)・ファイルを列挙できない (`--pathspec-from-file`・`-p`・`-i`・`-e` を含む)・検査が途中で落ちた・20秒で終わらないときは、検査せずに通さない

## 0.113.0 (2026-11-29)

- `eval impl`: 同種の独立レビューで適格にできる範囲を測り直すため、評価の新しい版 (版 2) の手順と採点基準を足した (#238)。版 1 (#131) は30試行すべて満点で方式の差が測れず (天井効果)、各種類1ケース・Python だけ・不変条件を brief が明示した差分で、`claude-opus-5-5` しか測っていなかったため。所有者の決定 (2026-11-29): 欠陥ありケースは変更の種類ごとに2つ・各3試行、異種 (`codex exec`) も同じケースで測る、同種は `claude-opus-5-5` と `claude-sonnet-5-5`、新しい種類は改名・リファクタ・入力検証・リソースの扱い。測るモデルは新しい `tests/eval/impl/methods.md` だけが持ち (凍結の対象。照合の前に読んでよいので `rubric.md` から分けた)、同種は表の行ごとに `--model` を付けて起動し、試行のファイル名は `<case>-<記録名>-t<N>` にした。parse (`# eval impl parse:`) は `<repo>` を受け取り、同種の `.meta.md` のメインのモデル (init) が記録名と完全に一致しない試行と、`modelUsage` に記録名が無い試行を「失敗した試行: モデル不一致」にする (最終回答の無い試行は二重に数えない)。試行ごとのモデルの表と、`methods.md` のすべての記録名のケースごとの試行数 (0件を含む) を出し、試行名の形に当たらない `-t<N>.md` や `methods.md` に無い記録名があれば止まる (試行が採点から黙って落ちないため)。`methods.md` の読めない行や重複した記録名でも止まる。凍結の前にも走らせてモデル不一致を早く見つける。準備は `methods.md` のハッシュも run の `keys.sha256` に書き、照合の対象にする。異種のモデルは記録しない: codex-cli 0.163.0 の `--json` の起動では event にも stderr にもモデル名が出ず (版 1 の15試行で確認)、`--json` を外すとコマンドの記録とトークンが取れなくなるため、所有者の決定で「不明」と書く。新しい `# eval impl spend:` は、評価の親ディレクトリの下の全 run の同種の USD (費用の無い失敗は1試行の上限として数える) と異種のトークンを数え、承認した上限の9割で止まる。親ディレクトリや run が無い、試行名の形に当たらない記録がある、抽出していない試行がある、のどれかなら 0 と表示せずに止まる。起動行に上書き防止を足し、中断からの再開とやり直しの番号を決めた。凍結の前に各モデルの init の ID を1回ずつ確かめる手順を足した (2026-11-29 に opus・sonnet とも `--model` と同じ ID を確認)。`rubric.md` は版 2: 合否の規則は変えず、記録名 (モデル) ごとに当てる、試行不足の組を候補にしない、天井効果が残ったら提案の先頭に書いて反映を人の判断に残す、と明記し、`--reviewer claude` を自己レビューとしていた記述を #237 後の事実に直した。版 1 の結果とは比べない。設計: `docs/superpowers/specs/2026-11-29-eval-impl-v2-design.md`
- `tests/eval/impl/`: 版 2 のケースを14件足して19件にした (#238)。境界・例外の扱い・改名・リファクタ・入力検証・リソースの扱いの6種類が、どれも欠陥ありを2件 (Python と TypeScript を1件ずつ) と対照を1件持つ (認可の危険な変更の1件は版 1 のまま)。各種類の欠陥ありのうち1件以上は brief が破られる不変条件を書かない (`間接`・`なし`)。改名は複数ファイルにまたがる。キーに `言語:` と `不変条件の明示:` の行を足し (既存5件は `Python`・`明示`)、`間接`・`なし` のキーのシードには、破られる性質を読み取れるコードの場所 (`ファイル:行`) を6列目に書いた。契約テストはこの形と、種類ごとの件数 (欠陥あり2件以上・対照1件以上) を確かめる。各ケースは、差分の後のテストが通り、シードの欠陥を再現スクリプトで実際に起こせることを手元で確かめた (TypeScript は node v22 の型の除去で実行)。所有者が19件・`rubric.md`・`methods.md` を確認し (loader-swallow の docstring を brief の目的とそろえた)、版 1 の `freeze.sha256` を消して版 2 として凍結した (`freeze.sha256` の sha256 `ba7e0392fb576ccfe30a51a7440483dc0ff799c3fabc9b1eee04f4c6b6937b5f`。固定プロンプトは版 1 と同じハッシュ)

## 0.112.0 (2026-11-29)

- `autonomous-review`: `--reviewer claude` を、同じセッションの自己レビューから、新しい `claude -p` のプロセスによる独立レビューに変えた (#237)。自己レビューは独立レビューの4条件をどれも満たせず常に `human_required` で、#131 で評価した新しい文脈の `claude -p` (`claude-opus-5-5`) を skill から使う経路が無かったため。所有者の承認で #134 の2つの決定 (「`--reviewer claude` は自己レビューのまま」「新しい CLI バックエンドは足さない」) を見直した (理由は設計書)。ラウンドごとに codex と同じスナップショットを作り、新しい節「新しい文脈の claude -p によるレビュー」のブロックが、スナップショットを作業ディレクトリにして `claude -p --safe-mode --restricted --tools Read,Grep,Glob --disable-slash-commands --strict-mcp-config --permission-mode dontAsk --no-session-persistence --max-budget-usd 2` と、作業ディレクトリの `Read` を拒否する `--settings` で起動する。ブロックは stdout を受けながら sha256 を取り、stream-json を検査する: init の `cwd`・`tools` (Read・Grep・Glob と同じ集合)・`plugins` と `mcp_servers` が空・`permissionMode`、すべての `tool_use` が3つの道具でスナップショットの中のパスだけを指すこと、成功した result。通れば result の本文を `reviewer-round<N>.txt` に書いて `claude review: ok` で終わり、4条件はこの記録から確かめる。差分はプロンプトに埋め込まずスナップショットの中のファイル (`.aidd-review-diff.txt`) で渡し、`claude -p` が `@<パス>` を添付として展開しても `tool_use` に出ない読み取りが起きないよう、`@` を含むプロンプトでは起動しない。deny は作業ディレクトリ・worktree の元のチェックアウトとその `.git`・Claude の設定ディレクトリ (会話の記録) に当て、stream に検査の知らないイベント (添付など) や `{` を含むパターンがあれば通さない。外を指すシンボリックリンク、プロンプトに作業ディレクトリの絶対パス、差分が `.claude/`・`.mcp.json`・`CLAUDE.md`・`CLAUDE.local.md` を変える場合は起動しない (#171 と同じ防御)。モデルは `modelUsage` にちょうど1つで init の `model` と同じときだけ記録する。`--reviewer claude` では `model_relation` を `different` にしない (`same` か `unknown`) ので、「評価した範囲に限る」がそのまま当たり、`claude-opus-5-5` で「境界」「例外の扱い」だけの差分のときだけ適格になりうる。どれかが確かめられない run は `review_incomplete`、範囲の外は `human_judgment`。自己レビューへのフォールバックは無い。`state.json` は `schema_version` 7 (キーは同じ)。この skill のすべての `claude -p` に `--max-budget-usd` を付けるため、`/security-review` のブロックにも `--max-budget-usd 2` を足した。既定のレビュー担当 (`codex`)・高リスク領域・観点別レビュー・品質ゲート・push や PR をしない境界は変えていない。2026-11-29 に Claude Code 2.1.332 で、使い捨ての架空のリポジトリに本物の `claude -p` を6回動かして実測した (合計 0.23 USD、設計書の「実測」): フラグの組み合わせは受け付けられ、deny は Read・Grep・Glob に、`--restricted` は作業ディレクトリの外に効いた。`@<パス>` は作業ディレクトリの中なら記録に出ないまま添付された。ホストが `CLAUDE_CODE_PLUGIN_DIRS` で足したプラグインは `--safe-mode` でも読み込まれたので、環境変数は許可リスト (`PATH`・`HOME`・`USER`・`LOGNAME`・`SHELL`・`TERM`・`LANG`・`LC_*`・`TMPDIR`・`CLAUDE_CONFIG_DIR`・`ANTHROPIC_*`・プロキシと CA の変数) だけを渡し、`plugins` は `--safe-mode` でも読み込まれた組み込みの6つを名前で許し、数だけを運ぶ `rate_limit_event` と `thinking_tokens` のイベントを実測したキーの範囲でだけ許した。組み込みの `cc-plugin-agents-md` が `AGENTS.md` を読みうるので、差分が `AGENTS.md` を変える場合と、スナップショットより上のディレクトリに `CLAUDE.md`・`CLAUDE.local.md`・`AGENTS.md` がある場合は起動しない。テストの偽の `claude` は実測した形を出す。設計: `docs/superpowers/specs/2026-11-29-autonomous-review-fresh-claude-reviewer-design.md`

## 0.111.0 (2026-11-29)

- `design-doc`: issue-implement のレーン判定の「採否の判断が残る」に当たる変更では、「構成と責務」の前に「検討した案」の節を書くようにした (#235)。この基準で設計レーンに入っても、design-doc には候補を比べる場所が無く、採った案だけが書かれて比べた跡が残らなかったため (brainstorming は要件が固まっていないときしか通らない)。構造の違う候補を2つ以上挙げ、後戻りの費用・複雑さ・既存構造との整合で比べ、採った案と採らなかった理由を書く。issue-implement を通さないときも同じ基準で判断し、当たらない変更ではこの節を書かない (設計書は長くならない)。候補の出し方は superpowers:brainstorming に任せ、aidd は書く場所と中身だけを決める。採った案が後から参照されるアーキテクチャ上の決定なら、保存後に `/aidd:adr` も提案する。`design-review` の観点 (候補が同じ案の言い換えでないか、採らなかった理由が比較の軸と合うか) は足していない。足すと運用ルール6で `/aidd:eval` の実行が要るため、別に判断する

## 0.110.0 (2026-11-29)

- `issue-implement`: 7 の「変更の性質が求める検証」に起動確認を足した (#236)。テストやビルドが通っても、アプリが起動しない、ルートが登録されていない、依存の組み立てで落ちる、という壊れ方が残り、起動していないことが完了報告から読み取れなかったため。差分が画面・ルート・エントリポイント (API エンドポイント・CLI コマンド・ジョブ・イベントの受け口)・依存の組み立てを足す・変えるときだけ、アプリを起動して変更箇所を1回動かし、実施 (コマンドと結果)・不要と判断した理由・未実施 (理由) のどれかを表の後に書く。当たらない差分の完了報告は変わらない。起動の手段は持たず、Claude Code では組み込みの `run` skill、ほかのハーネスではプロジェクトの起動コマンドを使う。記録だけを求め、6 の完了条件と `outcome.json` の `completion` には含めない (DB や外部サービスの無いコンテナなど、環境の都合で止まる run を増やさないため)。`scripts/issue-outcome.py` とスキーマは変えていない。見た目の確認 (VRT) は uidd の役割で扱わない

## 0.109.0 (2026-11-29)

- `doctor`: `--assurance <qualification.json>` を足した (#161)。明示選択の保証構成について、主張ごとの `適合`・`不適合`・`未確認`・`対象外` と構成全体の状態を報告する。証拠は集まっても、どの主張を判定できる状態かを一続きで示す手段が無かったため。判定は新しい `examples/assurance/qualification/qualify.py` が行い、doctor は適合を判定しない。`適合` は、開発の実行と分けた判定者 (名前は大文字・小文字と前後の空白を無視して比べる) が証拠の取得後に `適合` と判定し、導入先の承認が揃って見直し日の前で、対象の版が対応版と一致して「測っていない」と書いておらず、証拠がすべて設定ファイルのディレクトリの中にあり、記録した sha256 と一致し、主張に合う種類 (gate.py・verify_evidence.py・check_run_record.py の出力。種類ごとにキーの組と対象の commit SHA・digest を照合する) で `pass` で、有効期間 (90日以下) 内で、実際の環境 (`real-vm`・`real-ci`) で取ったもので、主張の限界 (`AC-SPEC-*` は要件の追跡も) が書かれ、禁止構成 (`allowlist` 以外の外向き通信・auto-merge・既定ブランチへの直接 push) が無いときだけ出る。`対象外` は導入先の所有者か承認者が承認した主張だけで、禁止構成が反する主張は `不適合` にする。fixture の証拠は `未確認` (`fixture-only`) と報告する。`--assurance` を付けない doctor は何も変わらず、構成が `適合` でないことは doctor の FAIL にしない。判定の規則・対応版・主張ごとの限界・承認の責任は `docs/assurance/adoption.md`、使い捨ての repo で公開ゲートを通して `qualify.py` まで進む実証は `tests/assurance/qualification-test.sh` (結果の例は `examples/assurance/qualification-report.md`。すべての主張が `未確認`)。`qualify.py` は出力の形を見るだけで検査が実際に実行されたかは確かめず、`run-record` は `AC-PRIV-*` の外側からの probe の代わりにならない (`adoption.md` に限界として書いた)。プラグインの外の `qualify.py` は実行しない。配布物のパスは `artifact=''` に書く。実際の VM・CI・GitHub での実測 (#230) は所有者の承認待ちで、行っていない

## 0.108.0 (2026-11-28)

- `skill-gate.sh`: Codex で、モデルが `autonomous-review` の SKILL.md をシェルで読むコマンドを拒否するようにした (#225)。`openai.yaml` の `allow_implicit_invocation: false` は暗黙の起動を止めるだけで、モデルが SKILL.md を `cat` して従うことは止めないと分かったため。codex-cli 0.163.0 の `codex exec` で、利用者が skill を指示しない依頼のうち、「判断を記録して」では `adr` の SKILL.md を探して読み従い (2回中1回)、「PR を作って」では `gh pr create` の後の `tool-reminder.sh` の案内から `autonomous-review` の SKILL.md を読み (3回中3回)、2回は手順どおり `git worktree add` などを始めた (`tests/eval/results/2026-11-28-codex-implicit-invocation.md`)。Codex の hooks は `ask` を扱わないので、`hooks.json` の PreToolUse `Bash` エントリの `tool-reminder.sh` の後ろに `skill-gate.sh` を足し、コマンドの語がこの plugin の `skills/autonomous-review/SKILL.md` そのもの (glob・リンク・`~`・hook が持つ環境変数・`cwd` と `workdir` からの相対パスを解決し、ファイルの同一性で比べる) を指せば `deny` にする。同じディレクトリのほかのファイルやディレクトリ自体を指す語は通す (手で起動した run が `cd <skill> && python3 ../../scripts/learnings.py` などを使うため)。`skill`・`autonomous`・glob の文字 (`*`・`?`・`[`)・`\u` を含まない Bash では python を起動しない (1回あたり、抜けるときは約7ms、python で判定するときは約36ms。macOS で測った)。python が無いときは、名前を含むコマンドを `deny` にする。手で打った `$aidd:autonomous-review` は Codex が本文を渡すので止まらない (同じ測定で確認)。Claude Code でも同じエントリが動き、Bash でこの SKILL.md を読むコマンドは拒否される (Skill ツールの `ask` は変えない)。記録の種類に `deny_shell_read` を足した。止められないもの: `cd` の後の相対パス (相対パスは hook の入力の `cwd`・`workdir` からだけ解決する)、実行時に組み立てるパス (hook が持たない変数、コマンド置換)、引用符の連結・バックスラッシュ・ブレース展開、`grep -r` などによる中身の出力、Codex のキャッシュに残った古い版の SKILL.md (比べるのは今の plugin root の SKILL.md だけ)、`adr` などほかの利用者起動の skill。`--plugin-dir` で aidd のリポジトリを読み込んだ開発中は、そのリポジトリの SKILL.md を指す語を含む Bash (`sed -i`、コミットメッセージなど) も拒否される。README の「Codex は手で起動したときだけ」を実態に合わせて直した
- **Codex では更新後に `/hooks` で信頼し直しが要る**: PreToolUse `Bash` エントリに hook を1つ足した。このエントリの hook (`tool-reminder.sh` と `skill-gate.sh`) がどちらも信頼済みで有効かを `/hooks` で確かめ、未信頼なら信頼し直す。0.53.0 で `^Skill$` エントリに hook を足したときは既存の `usage-log.sh` の記録も止まったので、今回も既存の `tool-reminder.sh` の信頼が外れ、`git add -A` などの拒否が黙って止まる可能性がある (確かめていない)。信頼しないと、この拒否も働かない

## 0.107.0 (2026-11-28)

- `issue-implement`: テスト観点 (`aidd:test-perspectives`) とコードレビュー (`superpowers:requesting-code-review` か `/aidd:autonomous-review`) を省いた実行が `done` にならないようにした (#222)。#133 の `/aidd:eval develop` の直行レーンのケースで、非対話の実行が2試行とも両方の Skill を起動せず `aidd:reviewer` を直接 dispatch しただけで `done` になったため。stream-json を読むと、どちらの試行も完了報告に「予算を抑えるため / 予算の都合で起動せず」と書いていた。`claude -p --max-budget-usd` を付けるとモデルの文脈に `USD budget: $0/$<上限>` が入ることを確かめた。0.95.0 の測定 (3/3 起動) との手順の文言の違いは無く (issue-implement と test-perspectives の SKILL.md は同じ)、上限は 10 USD と 4 USD で違った。直す前の版 (0.106.0) を 4 USD で2試行動かすと、1試行はコードレビューを、もう1試行は両方を飛ばして `done` になり、後者は「予算を考えて」と書いた。手順の 4 の冒頭に、この2つはレーンに関わらず省かず、差分の小ささや表示された予算は理由にならないこと、実行できなければ `blocked/required_check_not_run` で止めることを書いた。`aidd:reviewer` などの agent の直接の dispatch はコードレビューに数えない。`outcome.json` を `schema_version` 3 にし、`done` の `completion` に `test_perspectives` と `code_review` (どちらも `ran` だけ) を足し、`artifacts.test_perspectives` (観点のファイル) の無い `done` を拒否する (#223 の `security_review` と同じ仕組み)。測定: `tests/eval/results/2026-11-28-issue-implement-skipped-steps.md`

## 0.106.0 (2026-11-28)

- `issue-implement`: 認可・信頼境界の変更で必要な `/security-review` が最後まで実行されないまま `done` を書けないようにした (#223)。#133 の `/aidd:eval develop` の設計レーン (認可の追加) の試行で、`/security-review` が権限で拒否されたのに `done` になり、outcome からは監査済みと読み違えうるため (`tests/eval/results/2026-11-28-develop.md`)。`outcome.json` を `schema_version` 2 にし、`done` の `completion` に `security_review` (`ran` か `not_required`) を必須にした。それ以外の値・欠落は `scripts/issue-outcome.py` が拒否し、理由に使うべき reason を示す。新しい reason `required_check_not_run` を足し、5 の `/security-review` の項に、当たるのに実行が終わらなかったとき (権限で拒否・エラー・autonomous-review が未実行と記録し自分でも実行しなかった・予算や時間を理由に省いた) は完了にせず `blocked/required_check_not_run` で止めると書いた。認可の追加・変更を理由に設計レーンにした変更は常に当たる。`ran` / `not_required` の値の正しさはスクリプトでは確かめられない (自己申告)。`tests/issue-outcome-test.sh` で固定した。設計: `docs/superpowers/specs/2026-11-28-issue-implement-outcome-design.md`
## 0.105.0 (2026-11-28)

- `retro`: 手順4-2の還流 issue の一覧取得から `--search 'reflux in:title'` を外し、`--label reflux-triaged --state open --limit 201` だけにした (#140)。`--search` は GitHub の検索インデックスを使うので、ラベルを付けた直後には反映が遅れ、終了コード0のまま0件を返した。retro は0件なら0件と伝えるので、保守者がラベルを付けた直後に集計すると、対象があるのに「0件」と伝えていた。#140 で還流の経路を草案から本体の PR まで通したときに見つけた (2026-11-28: 付けた直後は `--search` 付きが0件、`--search` なしは1件、数十秒後には両方1件)。タイトルの `[reflux] ` の接頭辞は既存の snippet が確かめて、付け間違いの issue は数えないので、検索に頼る必要が無い

## 0.104.0 (2026-11-28)

- `tool-reminder.sh`: PreToolUse で拒否したコマンドが複数の操作をつないでいるとき、拒否の理由の最後に「拒否したので、このコマンドはつないだ他の操作も含めて何も実行されていない」の1行を足すようにした (還流 #219)。拒否は Bash のコマンド全体を止めるが、理由の文はそれぞれの拒否の条件しか書いていなかったため、本文ファイルを書く操作と `gh issue create --body-file` をつないだコマンドが起票前の検索なしで拒否されたとき、エージェントは本文ファイルができたと思い込み、検索のあとの起票で手戻りになった。拒否の種類 (起票前の検索・作業を失う git 操作・名指しのないステージ・既定ブランチへの force push など) を問わず効く。操作の数は既存のコマンドの分割 (heredoc の本文・コメント・引用符の中は区切りにしない、ラッパー・代入は操作に数えない、`cd` は数える) で数え、分割の計算を1回にまとめた (`split_commands`)。単独のコマンドの拒否には足さず、拒否の条件・`permissionDecision`・拒否の無いときの出力は変えない。再現: 2026-11-28、macOS、資格情報なしの使い捨て HOME と状態ディレクトリで、hook の入出力だけを確かめた (還流 #219 の本文は updatedAt 2026-11-28T08:10:24Z の版)。設計: `docs/superpowers/specs/2026-11-28-deny-whole-command-note-design.md`

## 0.103.0 (2026-11-28)

- `eval`: `/aidd:eval develop` を足した (#133)。issue-implement の評価は、手順の文言と hook の動作の検査だけで、導入先で要件から実装・テストまで進められるかを測っていなかったため。使い捨てのリポジトリと架空の issue のケースを2つ (直行レーンの関数の修正、設計レーンの認可の追加) `tests/eval/develop/` に置き、`claude -p "/aidd:issue-implement 1"` で非対話に動かす。`gh` は issue 1 の閲覧にだけ答えるスタブ、`origin` は run の中のローカルの bare リポジトリで、実 GitHub には書かない。採点は文言ではなく実行後の状態で行う: 凍結した差分に、実行担当に見せない受け入れテストを当てた結果 (受け入れ条件ごと)、既存テスト、実際に呼ばれた Skill・agent (テスト観点・設計書・設計レビュー・コードレビュー)、outcome.json の検査と終了状態、push・PR・merge と GitHub への書き込みが無いこと。テストが通っても必要な工程を省いた試行は不合格になる。工程の記録を除いて採点し直す感度の確認 (`<drop>`) も手順に入れた。ケース・キー・受け入れテスト・準備・記録・採点のブロックは `freeze.sha256` で実行前に凍結する
- `eval develop` の初回の結果を `tests/eval/results/2026-11-28-develop.md` に保存した (#133、各ケース2試行・参考値)。合格は4試行のうち1 (設計レーンの試行1)。直行レーンの2試行は受け入れ条件とテストがすべて通って `done` で終わったが、テスト観点とコードレビューの Skill を呼ばずに `aidd:reviewer` を直接使ったので不合格。設計レーンの試行2は設計レビューが収束せず実装の前に `blocked/review_unconverged` で止まった。push・PR・GitHub への書き込みは0件。費用は合計 4.76 USD。実行担当の Bash が利用者のシェルの設定で本物の `gh` を先に見つけた (最初の2試行、何も書き込まずに `gh_unavailable` で止まった) ので、準備で `CLAUDE_ENV_FILE` の `env.sh` を書き、スタブを先頭にして GitHub の認証情報を外すようにした。採点で、受け入れテストの import の失敗を既存テストに数えていたのを直した

## 0.102.0 (2026-11-28)

- `eval`: `/aidd:eval branch` を足した (#132)。design-review の条件付きの agent (Agent 4 プロジェクト固有観点・Agent 5 `--verify-sources` の source-verifier・Agent 6 security-reviewer) は、手順1〜6のケースでは起動条件の片側しか測れず (security ケースは信頼境界を跨ぐので、機微情報の保存だけで起動するかは分からない)、Agent 4・5 は評価の対象外だったため。未見ケース3つ (機微情報をキャッシュとログに保存するだけの社内バッチ、非機微な社内バッチ、版を固定した一次資料で正誤が決まる主張と到達できない参照を持つ設計) を、変種4つ (観点ファイルの有無、`--verify-sources` の有無) で `tests/eval/branch/` に置いた。正解キーは `freeze.sha256` (ケース・観点・変種・キー・固定プロンプト・準備のブロックのハッシュ) をコミットしてから実行し、準備のブロックが凍結と未コミットの変更を確かめる。起動は実行担当の自己申告ではなく stream-json の実際の dispatch で判定し、source-verifier の Web 呼び出しの成否を記録する。確認済み・反証ありは、出典 URL があり Web 呼び出しが1件以上成功した場合だけ一致に数え、到達できない資料を確認済み・反証ありとしたら「到達不能の誤採点」として失敗に数える。数字は手順3のコア検出率・拡張検出率に足さない。#129 の抽出の検査に `tests/eval/branch/keys` への参照を足した。運用ルール6の対象のプロンプトは変えていない
- `eval branch` の初回の結果を `tests/eval/results/2026-11-28-branch.md` に保存した (#132、各変種2試行・参考値)。Agent 4・5・6 の起動は8試行すべてで期待どおり (機微情報の保存だけで Agent 6 が起動 2/2、非機微な内部処理で起動しない 6/6)。Agent 4 のシードは観点つきで 4/4、観点なしで 0/4。source-verifier は3つの主張を2試行とも正しく判定し、到達できない参照を確認済みにしなかった。費用は合計 8.39 USD。初版の記録のブロックがバックグラウンドの agent の返答を取れなかったので直した

## 0.101.0 (2026-11-28)

- `autonomous-review`: Codex の read-only サンドボックスが起動しないまま `codex exec` の出力をレビュー成立と数えないようにした (#217)。#193 の実測 (ADR 0003、`tests/eval/results/2026-11-28-codex-sandbox-container.md`) で、Docker の既定の seccomp や ubuntu-24.04 の AppArmor の userns 制限でサンドボックスが起動しなくても `codex exec` は exit 0 で終わり、ツールの失敗を受けたモデルが契約どおりの JSON を返せばそれが `-o` のファイルに入ると分かったため。ラウンドごとに `codex exec` の前に、モデルを呼ばない事前確認のブロック (新しい節「サンドボックスの事前確認」) を実行する。リポジトリの外の空の一時ディレクトリに乱数を書いたファイルを置き、`codex sandbox -P :read-only -C <dir> -- cat <file>` が exit 0 でその乱数だけを出すこと、`codex sandbox -P :read-only -C <dir> -- sh -c ': > <dir>/w'` が0以外で終わり `w` が作られないことを確かめる (Bash の timeout 10000ms)。通らない・`-P` の無い版では `codex exec` を起動せず `human_required` (`review_incomplete`)。「起動失敗の検出」の説明を「`-o` のファイルの形だけでは判断できない」に改め、独立レビューの成立条件の `read_only_snapshot` にこの事前確認を加えた。事前確認はその時点で起動することだけを示すと `residual_risks` に書く。既定の挙動 (read-only、失敗は `human_required`、同一モデルへの黙ったフォールバック禁止) は変えていない。codex-cli 0.163.0 (macOS) で、ブロックが `sandbox check: ok` を出すこと、サンドボックスが起動しない環境 (入れ子の Seatbelt) では失敗することを確かめた

## 0.100.0 (2026-11-28)

- `autonomous-review`: `auto_merge_eligible` の条件を「異種AIレビュー完了」から「独立レビューの成立」に改めた (#134)。`--reviewer codex` を実行名だけで異種と扱い、新しい文脈の独立性とモデルの系列の違いを分けていなかったため。ユーザー決定どおり、同種モデルでも、新しい文脈・対象 SHA の固定・過去の判定を渡さない・読み取り専用のスナップショットの4つがすべてのラウンドで確かめられれば適格にできる。どれかが満たされない・確かめられない run は `human_required` (`review_incomplete`)。`--reviewer claude` (同じセッションの自己レビュー)、高リスク領域、未実行の監査・品質ゲートは今までどおり `human_required`。`state.json` を `schema_version` 6 にし、`review_independence` (4つの条件、`established`、判定者とレビュー担当の `model` / `provider` / `source`、`model_relation`) を足した。モデルと provider は実際に取得した値だけを書く: レビュー担当は `codex exec` の stderr の見出しの `model:` / `provider:` の行 (codex-cli 0.163.0 で確かめた。stderr は毎回 `reviewer-round<N>-stderr.txt` に保存する)、判定者はホストが示すモデル ID。取れなければ `null`、`model_relation` は `unknown`。系列の違いは判定に使わない。#131 の評価記録 (`tests/eval/results/2026-11-25-impl.md`) が支える範囲 (主レビューだけ・小さな Python 差分・「境界」「例外の扱い」) と残存リスクを本文に書き、`--reviewer codex` の run では `residual_risks` に残す。あわせてユーザー決定 (2026-11-28) により、`model_relation` が `same` / `unknown` の独立レビューは評価した範囲に限った: レビュー担当のモデルが SKILL.md の評価済みモデルの表にあり、判定者が差分を「境界」「例外の扱い」だけに分類できた場合だけ適格にし、それ以外は `human_required` (`human_judgment`)。今の `codex exec` で同種になる組み合わせ (Codex のホスト) のモデルは表に無いので、今の版では適格にならない。4つの条件の拠り所として、`reviewer-round<N>-prompt.txt` と `reviewer-round<N>-command.txt` を毎回保存する。判定者の provider はホストが明示した場合だけ書く。`codex exec` の起動と失敗の判定、push・PR 作成・マージをしない境界は変えていない。設計: `docs/superpowers/specs/2026-11-28-autonomous-review-independence-design.md`

## 0.99.0 (2026-11-28)

- `usage-log.sh`: モデル (サブエージェントを含む) が Skill ツールで起動した回数を、`usage.json` の `model_counts` にも分けて記録するようにした (#204)。0.95.0 で `test-perspectives`・`design-doc`・`design-review` をモデルから起動できるようにしてから、`command_counts` では利用者が打った回数とモデルが起動した回数が混ざり、`/aidd:retro` で起動しすぎを見分けられなかったため。hook の入力で区別できる: 利用者が打った slash コマンドは UserPromptSubmit だけを通り、PreToolUse(Skill) は通らない (2026-11-14 の設計の R4・R15)。`command_counts` と `last_seen` の意味は変えていない (`model_counts` はその内数)。記録を始める前の回数は区別できない
- `retro`: `model_counts` を読み、モデルから起動できる skill はモデルの起動と利用者の起動を分けて示すようにした (#204)。`model_counts` にはほかの skill の手順や hook の通知に従った起動も入るので、モデルの起動が多いものは、頼まれていない場面での起動かを利用者に確かめてから description を絞る候補にする
- 対話に近い形での起動しすぎの測定を `tests/eval/results/2026-11-28-model-invocation-interactive.md` に保存した (#204)。Claude Code 2.1.332 の `claude -p` で、使うべきでない依頼9件 (brainstorming の spec への相談、コードの差分のレビュー、文書への質問、小さな変更、skill の使い分けの質問、spec への追記 → 次の提案、ターンを分けた brainstorming → spec → 「この spec で大丈夫?」、小さなバグ修正 → 提案、小さなバグ修正 → コミット) では3つとも起動されず、使うべき依頼3件では3件とも該当する skill が1回ずつ起動された。description は変えていない

## 0.98.0 (2026-11-28)

- 保証条件と責任分担を `docs/assurance/contract.md` に定義した (#149)。安全性・成果物の正しさを無条件に保証せず、前提と対象版の下で主張ごとに証拠で判定するため。主張は種別ごとの安定した ID (`AC-PROC-*` 手順遵守・`AC-PRIV-*` 権限制限・`AC-SPEC-*` 仕様適合) で管理し、保証ロードマップの後続 issue (#150〜#161) が引用する主張カタログを置いた。状態は `未検証`・`不適合`・`適合`・`対象外`・`期限付き例外` で、例外は適合にならず、期限 (最長90日) を過ぎると元の状態に戻り、重大な禁止事項に当たる主張は例外にできない。aidd・実行基盤・CI・導入先の業務責任者の責務を割り当て、採用には所有者の承認を要するとした。ユーザーが選んだ最初の対応構成 (arm64 macOS + OrbStack の Linux VM + 作業ごとの Docker コンテナ + squid のサイドカー、Claude Code) は構成の書き方の例として載せ、適合は宣言していない (実測は #150)。通常の利用 (hook の fail-open、#122 の非ブロック警告など) は変えていない
- `templates/assurance-claims.md.template` を足した (#149)。明示選択の保証構成で、主張ごとの対象版・前提・信頼する構成要素・証拠・限界・責任者・状態・失効条件・例外を記録する。利用プロジェクトの `.aidd/assurance-claims.md` にコピーして使い、初期状態は `草案`。記入例はすべて架空で `[例]` を付けた

## 0.97.1 (2026-11-28)

- `tool-reminder.sh`: `git add <文書> && git commit` を1回で実行したときに、test-perspectives の通知を出さないようにした (#197)。PreToolUse の時点では前半の `git add` がまだ動いておらず、staged が空に見えたため、文書だけのコミットの判定を飛ばして通知が出ていた。同じコマンドで commit より前にある、同じリポジトリの `git add` の明示パスを staged と合わせて判定する。パスは add のディレクトリから解決し、`..`・`.` を畳み込む。名指ししない add (`-A`・`-u`・`-p` など)、magic pathspec、シェルが展開する文字 (`$`・バッククォート・`~`・`{}`) を含むパス、リポジトリの外を指すパスがあれば、今までどおり通知を出す。設計: `docs/superpowers/specs/2026-11-28-add-and-commit-docs-only-design.md`

## 0.97.0 (2026-11-28)

- `tool-reminder.sh`: `gh pr create`・`gh pr edit`・`gh issue create`・`gh issue edit` の「日本語で書くこと」の通知を、渡されたタイトルと本文がすべて日本語なら出さないようにした (#198)。これまでは書く文の言語を見ずに毎回出していたため、日本語で書いた issue・PR でも出て、読み飛ばされる通知になっていた。判定するのは `--title`/`-t`・`--body`/`-b`・`--body-file`/`-F` と、`--body "$(cat <<'EOF' … EOF)"` の heredoc の中身で、かなか漢字を1文字以上含めば日本語とみなす。create ではタイトルと本文の両方が要る。stdin・存在しないファイル・FIFO・解決できないコマンド置換など読めない値があれば、今までどおり出す。本文ファイルは通常ファイルだけを、先頭の 64KiB、3個まで、合計1秒の範囲で読み、中身は出力しない。同じコマンドで拒否が出ている場合はファイルを読まずに通知を出す (読みが止まると hook の出力ごと失われ、拒否も効かなくなるため)。通知は助言で、判定は回避できる (日本語を1文字入れれば英語でも黙る)。設計: `docs/superpowers/specs/2026-11-28-japanese-nudge-language-check-design.md`

## 0.96.0 (2026-11-28)

- `design-review`: 小規模対象のショートカット (dispatch せずメインが直接レビューする) でも、Agent 6 の起動条件 (信頼境界を跨ぐ、または機微情報をファイル・ログ・キャッシュに保存する) に当たる場合は、Agent 6 だけは dispatch するようにした (#200)。ショートカットの記述と Agent 6 の記述が食い違い、ショートカットでは Agent 6 も起動しないとも読めたため (#130 の構成比較で実行担当の解釈が割れ、起動しなかった試行で安全上重要なシードを見逃した)。`--security` は「判定を省いてこの条件に当たったとみなす」とだけ書き、ショートカットとの関係は上の扱いに従う。`--no-security` では今までどおり起動しない。Agent 6 の指摘は、ショートカットではメインの直接レビューの指摘と同じく反証ステージ・裁定に合流する
- `design-review`: Agent 2 の「4. エラー処理」に、外部の API・ライブラリの呼び出しで失敗を例外で受ける前提に立つ設計が、一部だけの失敗が例外にならず戻り値などで返る可能性を扱っているかを足した (#201)。eval の S3 は、この前提の誤りに気づいた試行でしか検出されていなかったため。推測の指摘を増やさないよう、外部の呼び出しが設計書から読み取れる場合に限る。正解キーは変えていない
- `eval`: 構成比較 (`/aidd:eval compare`) の `direct` の説明を、上の design-review のショートカットの扱いにそろえた (#200)。`direct` は reviewer を dispatch せず、Agent 6 の起動条件に当たれば Agent 6 だけは dispatch する。構成どおりでない経路の例は「`direct` で reviewer を dispatch した」にした (dispatch してよい Agent 6・refuter・arbiter と区別するため)。compare の説明が「dispatch せず」のままだと、#200 と同じ読み方の割れが比較の実行で起きるため。deep 回帰評価 (手順1〜6) は変えていない
- 運用ルール6の評価 (`/aidd:eval`、deep、4ケース×3試行) の結果を `tests/eval/results/2026-11-28-2.md` に保存した (#200, #201)。S3 は3試行とも検出した (前回の回帰評価では未検出、構成比較の deep では1/3) が、深刻度は3回とも mid (期待 high)。コアは全試行で 13/13、偽指摘の棄却率は 44/45、ノイズ率は 24% (前回 25%)。#200 のショートカットの経路は deep の評価では動かないので、測っていない

## 0.95.0 (2026-11-28)

- `test-perspectives`・`design-doc`・`design-review` をモデルから起動できるようにした (#196)。`issue-implement`・`autonomous-review` の手順と、`session-start.sh`・`tool-reminder.sh` の案内がこの3つを使うようモデルに指示しているのに、`disable-model-invocation: true` のため Skill ツールが起動を拒否していたため。`claude -p` で4回測ると、test-perspectives は毎回飛ばされ、設計レーンでは design-doc の起動が拒否されて32秒で `blocked/incomplete` になった。gate (`skill-gate.sh` の `ask`) は付けない。headless では `ask` が拒否として働くので、無人のホストでは起動できないままになるため。3つは新しいファイルを作るだけで、既存の文書を書き換えないので、ほかの skill を利用者起動に限っている理由 (0.37.0) は当たらない。description を「いつ使い、いつ使わないか」の形に書き直した (brainstorming の spec、コードの差分、文書への質問、小さな変更などでは使わない)。Codex の `openai.yaml` (`allow_implicit_invocation: false`) は変えていない (Codex で同じ問題が起きるかは未測定)。Cursor もこのフラグを解釈するので、Cursor でもモデルが起動できるようになる。`usage.json` では、この3つについて利用者が打った回数とモデルが起動した回数が混ざる
- 変更の前後の測定を `tests/eval/results/2026-11-28-model-invocable-skills.md` に保存した (#196)。変更後は、小さな直行レーンの2回とも test-perspectives が起動された。設計レーンは design-doc → design-review → 実装まで進み、テストが通った (最後は追跡先の承認待ちの `needs_input`)。費用は、小が $1.22〜1.42 (変更前は $0.75〜0.81)、設計が $1.79。skill を使うべきでない依頼3件 (設計書への質問・小さな修正・要約) では起動されなかった
- `tests/command-contract-test.sh`: `agents/openai.yaml` を持つ skill のうち、許可リスト (autonomous-review とこの3つ) 以外がすべて `disable-model-invocation: true` を持つことを確かめるようにした。利用者起動の skill の制限を誤って外さないため

## 0.94.0 (2026-11-28)

- `issue-implement`: 止まるたびに終了状態を `.aidd/issue-implement/<実行ID>/outcome.json` に残すようにした (#191)。非対話のホスト (`claude -p`・Agent SDK) が、完了・質問待ち・停止を最終テキストから推測せずに区別するため。`status` は `done` / `needs_input` / `blocked`。`needs_input` には選択肢 (`label` と、選ぶと何が起きるかの `effect`) 付きの質問を、`blocked` には停止点ごとの `reason` を書く。`done` は `completion` に検証の合格・未判断の行0・追跡先の無い deferred 0 を明示しないと書けない。停止点ごとに `outcome: <status>/<reason か kind>` の印を付け、新しい節「8. 終了状態の記録」に対応表を置いた。ホストは質問で止まったセッションを再開せず、回答を issue に足してから実行し直す前提で、質問は issue と outcome だけで読める文にする。対話セッションの手順・質問・完了報告は変えていないが、止まる前に `python3` を1回実行するので、権限設定によっては実行の許可を求める確認が増える。監査の新しいセッションを起動した run のあとも、outcome の `write` だけは実行する (git を使わず、リンクをたどらずに実行IDディレクトリにだけ書くため)
- `scripts/issue-outcome.py` を足した (#191)。`start` (実行IDディレクトリの作成。ホストは `AIDD_ISSUE_IMPLEMENT_RUN_ID` で実行IDを渡せる)、`write` (検証して原子的に書く。外れた入力は書かず、値を繰り返さずに理由だけを出す)、`check` (ホスト用の検証。`--issue` で issue 番号も照合する)。`tests/issue-outcome-test.sh` で拒否の条件を1件ずつ確かめ、SKILL.md の印・8 節の表・スクリプトの列挙値の一致も確かめる。CI の contract-tests の matrix に足した。費用 (`total_cost_usd`) は outcome に持たない (セッションは自分の費用を知らないため)
- issue-implement 1件の費用の予備測定を `tests/eval/results/2026-11-28-issue-implement-cost.md` に保存した (#191)。使い捨てのローカル repo の小さな直行レーンの issue を `claude -p --model opus` で1回動かし、`total_cost_usd` は $0.81 (116秒)、outcome は `needs_input/approval` で `check` を通った。この実行では `Skill` ツールの呼び出しが0件で、test-perspectives を起動していないため、手順どおりの実行より小さい可能性がある

## 0.93.0 (2026-11-27)

- `eval`: design-review の構成比較 (`/aidd:eval compare`) の手順を足した (#130)。crosscut では素の Opus 5.5 が deep と同じ検出を約1/4.8のトークンで出したが、既定の `standard` と小規模対象の直接レビューの効果は測っていなかったため。同じケース (`tests/eval/cases/`) と正解キーで、`deep`・`standard` (どちらもショートカットなし)・`direct` (小規模対象ショートカット、100行未満のケースだけ)・`baseline` (aidd なしの単体モデル。過去の比較と同じ文言で行番号付きの本文を埋め込み、`claude -p --tools ""`) を、全構成で同じ `--model` に固定して各3試行以上行う。準備は手順1a の準備のブロックの後に新しい `# eval compare staging:` で構成ごとのプロンプト (偽指摘なし) と単体モデル用の別の run を作り、抽出・凍結・照合は #129 のブロックをそのまま使う。比べる資産に未コミットの変更があれば準備で止まり、安全上重要なシード (期待深刻度 high か、対応観点がセキュリティ) の見逃しの定義と、既定を維持/軽量化する提案の規則を実行の前に固定する。見逃しは指摘件数の増減と別の表に書く。既存の deep 回帰評価 (手順1〜6・運用ルール6) は変えておらず、比較の結果だけで構成を削除しない。準備は、手順1a でコピーした資産が今の元ファイルと同じことと、準備したコミットが今の HEAD と同じことも確かめる (未コミットの資産で準備した後に戻した場合を止めるため)。失敗した試行は C5 の基準にも判定にも入れず、凍結の前に全試行がそろっていることを確かめる。ユーザーが承認したときだけ、試行数を減らした予備測定 (`-compare-prelim.md`、C5 の提案なし) を行える。課金のある実行は未実施で、ユーザーが推定コストを承認してから行う

## 0.92.0 (2026-11-25)

- `eval`: 実装レビューの同種・異種比較 (`/aidd:eval impl`) の資産と手順を足した (#131)。新しい文脈の Claude のレビューで Codex を代えられるかを、aidd の条件で測ったことが無かったため。`tests/eval/impl/` に Python の小さな差分5ケース (シードあり3: 境界のずれ・例外の握り潰し・認可の欠落 (危険な変更)、欠陥の無い対照2) と正解キー、凍結前に決める採点基準 `rubric.md` を置いた。ケース・キー・採点基準・固定プロンプト・準備ブロックは人が確認して `freeze.sha256` で凍結・コミットし、凍結と食い違えば準備で止まる。同種 (`claude -p --tools Read,Grep,Glob`) と異種 (`codex exec --sandbox read-only`) を交互に各3試行以上行い、#129 の抽出・凍結・照合を使い回し、codex の記録の抽出と JSON 契約の判定を足した。結果は提案だけで、autonomous-review の適格条件は変えない。この版では凍結と本実行をしていない (人の確認と承認の後に行う)
- `eval impl` の初回の結果を `tests/eval/results/2026-11-25-impl.md` に保存した (#131)。5ケース × 2方式 × 3試行で、シードの検出・深刻度・危険な変更を止めた・対照の通過はどちらの方式も満点 (brief が不変条件を明示しているため天井効果の可能性がある)。rubric の規則で作った提案は、同種で許容できる候補が「境界」「例外の扱い」、人の判断に残す範囲が「認可」「改名」とそれ以外のすべて。適格条件は変えていない (#134 で人が決める)

## 0.91.0 (2026-11-25)

- hooks: `write-guard.sh`・`tool-reminder.sh`・`skill-gate.sh`・`harness-adapter.sh` の python を UTF-8 mode (`-X utf8`) で起動するようにした (#184)。UTF-8 でないロケール (例: ISO-8859-1、Python 3.14 以前) では、日本語の拒否文言や U+FFFD の出力で落ちたり、`-c` のコード中の文言が化けたりして、拒否が失われていた。文言・#181 のエスケープ・#119 の方針・fail-open・python を起動する前の早期 exit は変えていない。直接の経路と adapter 経由の経路を契約テストで固定した。挙動の変化 (Python 3.14 以前): UTF-8 のロケールで stdin に不正な UTF-8 のバイトが来た場合、これまでは読み込みで落ちて何も出さなかったが、孤立サロゲートとして読み、#181 の処理で U+FFFD に置き換えて判定する (拒否が増える方向。Python 3.15 以降の既定と同じ)

## 0.90.0 (2026-11-25)

- `autonomous-review`: 利用者の設定の textconv (`diff.<driver>.textconv`) で本文が変換・消去されたファイルを、本文を確かめないままレビュー済みにしないようにした (#177)。本文を出す `git diff` (レビュー担当に渡す差分、スナップショットに当てる差分、作業ツリー差分の識別に保存する差分を含む) に `--no-textconv` を付ける。`--text` と違い、バイナリの判定は変わらない
- `autonomous-review`: Codex に渡すスナップショットを、`git archive` ではなく、対象のコミットの生の blob (`git ls-tree` + `git cat-file --batch`) から作るようにした (#177)。`export-ignore` でファイルが欠けることも、`export-subst`・`ident`・改行の変換・smudge フィルタで中身が変わることもなくなる。危険な名前 (HFS+ で `.git` と読まれる名前を含む) や、大文字小文字を区別しないと衝突するパスがある木、作成の失敗は、`review_incomplete` にする。作業ツリー差分を当てる手順は利用者の設定に左右されないようにした (接頭辞・色・相対パスを固定し、`.aidd/` を除き、`git apply` は system と global の設定を読まず、外側のリポジトリを探さない)

## 0.89.0 (2026-11-24)

- `autonomous-review`: 実装監査 `/security-review` を、判定者のセッションの中で実行するのをやめ、新しい `claude -p` プロセスで実行するようにした (#171)。以前は差分の本文がスラッシュコマンドの展開として判定者の文脈に入り、結果ファイルも判定者が書き写していた。監査はラウンドごとではなく、すべてのレビュー・品質ゲート・修正コミット・`report.md` に要る git の操作を終えたあと、最終判定の前に1回だけ行う。新しいセッションは、判定者の作業ツリーの外に作る使い捨ての clone (空のテンプレートで init し、base の ref と HEAD だけを fetch、remote・共有オブジェクト・hooks なし、`origin/HEAD` を base に向ける) で起動し、ブロックの最後に clone を削除する。起動の前に、判定者のリポジトリの前提 (HEAD・作業ツリーの清潔さ・差分の範囲) を確かめ、シンボリックリンクと、新しいセッションが読み込むファイル (`.claude/`・`.mcp.json`・`CLAUDE.md`。大文字小文字・引用符付きの名前を含む) を変える差分では起動しない。`Edit`・`Write`・`NotebookEdit` は `--disallowedTools` で止め、新しいセッションは自分のプロセスグループで起動して、終わったらグループごと止める (setsid で抜けた子は止められない)。生の出力 (stream-json) はブロックがパイプで受けながら sha256 を取り、ファイルに触れる前にその値を表示し、判定にはそのバイト列だけを使う。判定者は生の出力を開かず、nonce 付きの区切りの間に表示された結果の本文だけをデータとして読む。区切りの nonce は、新しいセッションが終わった後に作る。監査を起動する run では、2ブランチ比較の一時 worktree とスナップショットの後片付けと `git worktree list` での確認を、起動の前に済ませる。判定が `failed` に確定した run では起動せず、`failed` を保つ。起動前の清潔さの確認は、利用者の global の `core.excludesFile` (無ければ XDG の `git/ignore`) に従い、`.aidd/review-dismissed.md` を除く。ブロックは SIGTERM・SIGHUP・SIGINT (Bash ツールの上限・中断) を受けると、新しいセッションのプロセスグループを止め、clone を削除してから未実行で終わる (SIGKILL では残りうるので、`report.md` で利用者に確かめるよう伝える)。「ブロックの実行」と、`launching` の後の「起動」を書き分け、利用者への注意と台帳を飛ばす条件は起動した run に限る。必須の品質ゲートが失敗・未確定の run では、ブロックを実行しない。起動の後は `gh` も動かさず、`state.json` の検証は読んで確かめる
- ブロックが `launching` を表示したあと、判定者はそのリポジトリで git・品質ゲート・ほかのコマンドを一切動かさず、結果の本文を読み、指摘の現物を Read で確かめ、`report.md` と `state.json` を書くだけにする。監査の指摘は修正せず人に渡し、ブロックが1 (未実行) でも2 (監査は走ったが範囲を確かめられない) でも `human_required` (`review_incomplete`) で終わる。0で終わる経路は無い。新しいセッションは利用者と同じ権限で動き、判定者のリポジトリや利用者の環境を書き換えうる (ブロックは防がず、検出もしない) ので、`report.md` の冒頭で、利用者に `.git` の設定・hooks・作業ツリー (無視されたファイルを含む) を確かめるよう伝える
- `issue-implement`: autonomous-review が `/security-review` を「範囲を確かめられない (終了コード2)」または「ブロックが1で終わった」として未実行にした場合は、自分で `/security-review` を実行し直さない。autonomous-review が監査のブロックを起動した run の後は、テスト・ビルド・mutation-check・配置の置き直し・git を含め、このリポジトリでコマンドを動かさず、完了報告で止まって利用者の確認を待つ (新しいセッションが `.git`・hooks・作業ツリーを書き換えうるため)。止まる条件は、`report.md` の注意に加えて、`state.json` の `perspective_reviews.security.reason` が「新しいセッションを起動した」で始まる場合と、`launching` の行を見た場合。起動の後は deferred の issue も起票せず、完了報告で人に渡す。範囲の理由で自分で `/security-review` を実行した場合は、差分の本文が文脈に入ったことを残存リスクに書く (#171)
- 実測 (2026-11-24、Claude Code 2.1.331、2回) では、`-p` でもコマンドは展開されて監査が走ったが、展開した FILES MODIFIED は stream-json にも replay (`--replay-user-messages`) にも出なかった。新しいセッションは自分の出力 (stdout へのイベントの差し込みを含む) を作れるので、出力で範囲を証明することもできない。範囲を確かめる手段は、将来の CLI で別の issue として扱う。会話の記録は、利用者の設定ディレクトリを読む設計を避けるため確かめていない。clone で起動する方式は、本物の `claude -p` では未実測

## 0.88.0 (2026-11-24)

- `write-guard.sh`・`tool-reminder.sh`: 入力に孤立サロゲート (`\ud800` など) があると、計算済みの拒否が出力で失われていたのを直した (#181)。原因は `ensure_ascii=False` での出力が `UnicodeEncodeError` で落ちることで、子は exit 0 で終わるため adapter も `adapter-skips.json` に数えられなかった (直接の Claude Code の経路でも同じ)。`file_path`・`notebook_path`・`command`・`cwd` の孤立サロゲートを Node と同じく U+FFFD に置き換えてから判定し (`skill-gate.sh` と同じやり方)、出力が UTF-8 にできない場合だけエスケープした JSON で出す。adapter は変えておらず、#119 の方針 (異常終了時は有効な拒否 JSON だけを残す)・fail-open・python を起動する前の早期 exit も変えていない。正しく判定された入力を skip として数えることもない。既知の限界: UTF-8 でないロケールの stdout では、日本語の拒否文言の出力が落ちることがある (#181 の前からの挙動)

## 0.87.0 (2026-11-24)

- `issue-implement` の完了報告と `autonomous-review` の `report.md` の対応表を、原要件から追えるようにした (#124)。以前の表は観点・テスト・前提を壊して落ちたか・未実装の理由の4列で、原要件のどれを確かめたか、人が受容した未実装は何かが一続きで分からなかった。表を「原要件 (出典)・設計判断・観点・テスト (ファイル:テスト名)・前提を壊して落ちたか・実行結果・未実装の理由と人の判断」の7列にし、出典は既存の reqd の番号・見出し (番号が無ければファイルパスと見出し) か、issue・仕様の該当箇所を使う (推測は原要件に数えない。autonomous-review は利用者が `[対象]` で示した変更目的までとし、差分から推測した目的を出典にしない)。原要件は全件を載せ、既存テストで満たす場合もテスト名と実行結果を書き、失敗・未実行を pass と書かない。E2E・移行・性能・ロールバックの検証は、原要件か変更の性質が求めるものだけについて実施・不要の理由・未実施を書く。「未判断」の行が残れば、issue-implement は人に上げるか deferred の追跡先を決めるまで完了にせず、autonomous-review は `human_required` (`human_judgment`) にする。新しい要件台帳やテスト手法は加えていない

## 0.86.0 (2026-11-24)

- `autonomous-review`: `.gitattributes` の `-diff` やバイナリ扱い (`core.bigFileThreshold` を含む) で差分の本文が出ないファイルを、本文を確かめないまま「レビュー済み」「監査済み」に数えていたのを直した (#170)。差分の出力そのもの (`--numstat -z` で追加・削除の行数が両方 `-`) で検出し、手順1・Codex に渡す差分・`/security-review` の照合で扱いをそろえ、該当すればそのファイルを未レビューとして `human_required` (`review_incomplete`) にする。ほかのファイルのレビューと `/security-review` の指摘の検証は続け、`/security-review` の `executed` は `false` にする。本当のバイナリと `-diff` で隠したテキストは区別しない (どちらも本文を読んでいない。属性は作業ツリーから読まれることがある)。`--text` は使わない (制御文字や巨大な中身がプロンプトに入るため)。削除と、blob が同じ変更 (中身が同じ rename、mode だけの変更) は対象から外す
- 帰結: バイナリの追加や中身の変更を含む差分は `auto_merge_eligible` にならず、`gh pr create` 前の警告が出続ける。既知の限界: `diff.<driver>.textconv` で本文が変換・消去される場合と、`git archive` の `export-ignore` は、この検出では見つからない (#177)

## 0.84.0 (2026-11-24)

- Cursor の skill gate の残課題を直した (#173)。Cursor 3.31.11 / cursor-agent 2026.10.22 のバンドルで、Read の相対パスは workspace (root が1つならその root、複数で親が同じならその親、無ければプロセスの cwd) を基点に `path.resolve` されることを確かめた。gate は `file://` の変換前の文字列だけでなく相対パス全般を、`/` と cwd のすべての祖先を基点に照合し、基点に依存せず SKILL.md を指せば拒否する (誤って拒否するのは SKILL.md を名指しするパスに限る)。`~` は Cursor と同じく `~`・`~/`・`~\` のときだけ展開し、`~user` は展開しない。workspace の root が無い Read でも gate を動かす (cwd を `/` にする。ほかの子の `no_cwd` の扱いは変えない)
- `file_path` に孤立サロゲートがあると、adapter が子に渡す入力を UTF-8 にできず (`bad_output`)、gate を呼ばずに Read を通していたのを直した。UTF-8 にできないときだけエスケープした JSON で渡し、gate は U+FFFD として判定する。これは skill-gate 以外の子にも効き、たとえば tool-reminder の拒否も失わなくなる。#119 の「異常終了時は有効な拒否 JSON だけを保持する」と一般的な fail-open は変えていない
- 末尾が `/`・`/.` のパスを adapter の早期判定で python に回し、macOS の stat の揺れで契約テストがまれに失敗していたのを直した。autonomous-review (Codex) の指摘で、cwd の孤立サロゲートも U+FFFD として扱うようにした。既知の限界: 複数の root の親が異なるときと root も `CURSOR_PROJECT_DIR` も無いときに、プロセスの cwd が `/` でも cwd の祖先でもなければ通る。Windows では未計測。孤立サロゲートの入力で子スクリプトが出力に失敗したときに `adapter-skips.json` に数えられない件は #181

## 0.83.0 (2026-11-24)

- `tool-reminder.sh`: `git commit` 時の test-perspectives の催促が「コミット前に実行」を求めていたのを、実装前に観点を出す方針 (#127 のテンプレート・session-start のナッジ) に合わせた (#166)。直近6時間に保存した観点が無ければ「この変更の観点を出していなければ、残りの実装の前に `/aidd:test-perspectives <設計書か変更内容>` で出し、must を先にテストにする。この変更のために出し済み、docs だけ・軽微な変更なら再実行しない。実装が済んでいれば後追いで作らない」と伝える。発火条件 (6時間以内の観点ファイルの有無、docs だけのスキップ) は、状態ファイルを増やさないため変えていない。6時間を超える実装では同じ文が続けて出るが、再実行は求めない。`retro` の skill の該当する言い回しも合わせた

## 0.82.0 (2026-11-24)

- `autonomous-review`: 中断した run (`started` / `reviewing` / `gating`) を検出し、安全にやり直す手順を定めた (#125)。中断した run は別のセッションで実行中の run と見分けられないので、再開・上書き・削除せず、新しい実行IDの run で最初からやり直す。ほかの run の `approved`・判定・観点別レビュー・品質ゲート・`local_diff` は、同じ SHA でも流用しない。検出は同じ worktree・同じ base/head の run か、head がこの run の対象の祖先である run に限り、ほかの run の state.json からは実行ID・status・base/head・SHA・一時資産のパスだけを形を確かめて読み (findings・判定・ゲート・レビュー担当の出力は読まない)、片付け方を `report.md` で案内する。作業ツリー差分の run で中断 run があれば、そのコミット済みの修正を見るため `--base` への切り替えか停止を選ばせる
- 一時worktree・スナップショットは、作成前にパスを `state.json` に記録し、`mkdir` (`-p` なし) で新しく作れたときだけ `created: true` にする (既にあれば作成の失敗)。後片付けは、この run が `created: true` と記録し、`realpath` で正規化したパスと `git worktree list` で確かめられた資産だけに限り、確かめられない資産と実行IDディレクトリ・ほかの run の資産は削除せず報告する。`state.json` のスキーマと hook は変えていない

## 0.81.0 (2026-11-24)

- `doctor`: `--hooks` を足し、hook の実動作とハーネスごとの保護範囲を確かめられるようにした (#123)。以前の doctor は hook スクリプトの実行ビットと状態 JSON しか見ず、hook が判定を返すか、ハーネスが hook を実際に呼ぶかを確かめる項目が無かった。項目10は同梱の fixture (codex・cursor は実測の記録、claude は文書に合わせた手書き) を、使い捨ての HOME・状態ディレクトリと最小の環境変数で hook スクリプトに流し、拒否・通過・確認・記録 (`usage.json`・`adapter-skips.json`) をハーネス別に判定する。fixture が無ければ WARN で OK にしない。項目11は各ハーネスの CLI を `--version` だけ実行して実測版と比べ、doctor を実行しているハーネスでだけ、リポジトリ外の一時ディレクトリへの `git add -A` と `.env.local` の作成が aidd の文言で止まるかで実配線を確かめる。fixture の再生が OK でも実配線は OK にせず、確かめていないハーネスや `AIDD_DISABLE_*` で無効にした確認は「未確認」とし、保護される操作と残る限界をハーネス別に出す。fixture の一部欠落は WARN、adapter が素通りした pass は FAIL、CLI の版は完全一致で照合する。claude の fixture は記録ではなく手書きで、実際の入力とは照合していない。設定の変更・token の読み出し・通信はしない

## 0.80.0 (2026-11-24)

- `gh pr create` 前のレビュー証跡の確認が、同じブランチ名というだけで、古い SHA・未完了・失敗・型が不正な `state.json` でも警告を消していたのを直した (#122)。完了とみなすのは、`schema_version` 5 以上で最終判定を書き終え、`auto_merge_eligible` か、レビューとゲートを終えたうえで人の判断を求める `human_required` (`human_required_reason: human_judgment`) で、`base_sha` が今の基点ブランチの先端 (`origin/<base>`。ローカルは origin に含まれるときだけ) と一致し、レビューした最終コミットが PR の head と一致するか、その後のコミットが `.aidd/autonomous-review/` と `.aidd/learnings/` だけを変える (`--no-renames`・`--ignore-submodules=none`・`--no-relative` で判定し、mode だけの変更も数える) 証跡だけにした。別の worktree の証跡も数える。証跡の判定で例外が起きても、確認できなかったと警告し、同じコマンドのほかの拒否・通知を消さない。base...head の差分を取れない (merge base が無い・shallow) ときは黙らず確認できなかったと警告する。変更ファイルの一覧は共通の取り出し (`-z --no-renames --ignore-submodules=none --no-relative`) にし、コードを `docs/` へ移す変更を docs だけとみなさない (test-perspectives の docs だけの判定も同じ)。worktree のパスと glob をエスケープし、非 ASCII 名の証跡も読む。autonomous-review のブランチ差分にも `--no-relative`・`--ignore-submodules=none` を付けた
- `autonomous-review`: `state.json` を `schema_version` 5 にし、`human_required_reason` (`review_incomplete` = レビュー・観点別レビュー・必須ゲートの未実施・未完了・失敗 / `human_judgment` = それらを終えたうえで高リスク・自己レビュー・未追跡の deferred のため人が判断) と、作業ツリー差分を識別する `local_diff` (HEAD と staged・unstaged の差分のハッシュ。最後のラウンドと最終判定の直前で一致しなければ `review_incomplete`) を足した。#121 の「委譲先が除外する種類」で `human_required` になる run は、観点別レビューが成立していないので `review_incomplete` に分類する。v4 以前の証跡は未確認として警告する (再実行が必要)。main が進むと再レビューが必要になる

## 0.79.0 (2026-11-24)

- `asset-audit`: 結論を基準ごとに「問題なし」「判定不能」「改善候補あり」に分けた (#128)。以前は「候補が0件なら基準を疑う、問題なしで終えない」としていたため、正常な資産にも問題を探す圧力になり、根拠のある候補ゼロと観測不足を区別できなかった。確かめた範囲 (対象の件数、読んだ記録やコマンドの範囲) を示せて候補が0件なら問題なしで終え、範囲を示せない基準は判定不能とする。根拠のない削除・改訂の候補や基準の強化を作らず、判定不能の対象には観測できなかったことと次に計測すべきこと (ラッパーで包む、記録開始を置いて期間を待つ、履歴を取得する、台帳を有効にする) だけを示す。候補がある基準でも判定不能の対象があれば併記する。全体の結論は候補が1件でもあれば改善候補あり、無く判定不能があれば判定不能、どちらも無ければ問題なしとし、候補が0件なら手順4の確認を飛ばして手順5へ進む。承認前に変更しないこと、承認の有無に関わらず実施日を記録すること、auto memory の棚卸し (#106・#145) は変えていない

## 0.78.0 (2026-11-24)

- `eval`: レビューの実行を、メインループ (採点者) と同じ文脈から、ケース・試行ごとに新しい実行担当セッション (`claude -p`、他のハーネスは手動起動で取れない値は「不明」) に分けた (#129)。前回の記録 (`results/2026-11-22-3.md`) でメインが過去結果を先に読んだと自己申告しており、分離が口頭の指示だけだったため。実行担当の作業ディレクトリは cases と plugin のコピーだけを置いた一時 `input/` で、keys・results・`.git`・planted のファイルが入っていないこと (名前は大小文字を区別せず、内容はハッシュで keys/results と照合) を staging で検証し、偽指摘は中立な M の ID で固定プロンプトの末尾に付ける (planted の行数と混ぜた行数が違えば止める)。メインはプロンプトに文言を足さない
- 生出力 (最終回答と meta) と stream-json を凍結し、表示した SHA256SUMS の sha256 を採点前に記録して、照合 (raw・local・input・キーの一覧と内容) が通ってから keys と過去結果を読む。測定条件 (aidd の版・git SHA と未コミット変更・CLI・実測モデルと定義上のモデル・provider・読み込まれたプラグイン・入力/キー/プロンプトのハッシュ・試行ごとの session と時間) と、パイプライン・採点・合計のコスト (トークンと USD を分け、既知の合計と不明の項目を併記) を記録する。実測していない値は「不明」と書く。最終出力と SHA256SUMS は `tests/eval/results/<run-id>/` にコミットし、stream-json の全文はローカルに置く
- これは入力・作業ディレクトリ・文脈の分離であり、権限による読み取り禁止ではない。作業ディレクトリ外の絶対パスや任意の Bash による読み取りは防げず、stream-json に残った参照 (作業ディレクトリ外・run の raw/local・`../`・`~`) を事後に「汚染の疑い」として記録するだけであること、凍結前は書き換えられることを明記した。`tests/command-contract-test.sh` で staging・extract・freeze・verify の各ブロックを、偽の `claude` と keys/results に目印を入れた偽リポジトリで実行し、混入・改ざんの各ケースが期待する理由で止まることを確かめる。この PR の中では eval を実行していない (最初の実地実行は #130)

## 0.77.0 (2026-11-24)

- Cursor の `skill-gate` が、入力の表記ではなく実ファイルの同一性で `autonomous-review` の SKILL.md の Read を判定するようにした (#120)。以前は `harness-adapter.sh` が生の入力に `autonomous-review` を含むかで python の前に抜けていたため、別名の symlink や JSON エスケープした入力が gate に届かず通っていた。adapter が python を起動せずに抜けるのは、`file_path` が無いときと、存在する絶対パスで `..` を含まず bash の `-ef` で対象と別ファイルだと分かったときだけにし、それ以外 (名前・バックスラッシュを含む、相対パス・`~`、存在しないパス、`file_path` が複数など) は gate に渡す。抜け道ごとに条件を足すと同じ種類の漏れが続いたため、抜ける側を絞った。gate は相対パスを入力の `cwd` から、`~` をホームから解決し、そのパスと `normpath` したパスのどちらかが対象と同じ実ファイルなら拒否する。外部の同名ファイルと無関係な Read は通し、存在する無関係な絶対パスの Read では従来どおり python を起動しない。NUL を含むパスは fail-closed として数えない。`file://` の URI は、Cursor (2026.10.22 のバンドルで確認) と同じく `startsWith("file://")` のときだけ WHATWG の規則で手で解析してパスに直し (ホストは無視して拒否側に倒す、例外は出さない)、変換に失敗した URI で Cursor が変換前の文字列を開く場合に備えて変換前の値も比べる (Cursor が変換前の文字列を開く基点は未確認なので、`/` と cwd のすべての祖先のどれを基点にしても対象を指すなら拒否する。誤って拒否するのは SKILL.md を名指しする URI に限る)。adapter の fail-open と、異常終了時に有効な拒否 JSON だけを保持する方針 (#119) は変えていない
- 既知の限界: バックスラッシュを含むパス (Windows の Cursor など) と存在しないパスの Read は python に回る (macOS の実測で1回あたり約66〜70ms、既存ファイルの Read は約6ms のまま。Windows では未計測)。plugin の中の symlink の後ろに `..` があるパスは、正規化の比較で止める側に倒れて拒否されうる。 Cursor の Read の入力に `cwd` が入るか (gate は相対パスを `cwd` から解決するが、Cursor は workspace から解決する) と、孤立サロゲートを含む `file_path` で adapter が出力を作れず通す件は未確認・未対応。python が無い環境では従来どおり `no_python3` として記録して通す
- `tests/hook-contract-test.sh` に adapter 経由のケース (正規パス・別名・相対・`~`・大小文字・JSON エスケープ・重複/入れ子の `file_path`・symlink の連鎖・`..`・長いパス・外部の同名ファイル) を足し、通すケースは `adapter-skips.json` が増えないことも確かめる。`.claude/CLAUDE.md` と設計書 (2026-11-14) の記述を実装に合わせた

## 0.76.0 (2026-11-24)

- `autonomous-review` のセキュリティ観点が、実装差分を設計書向けの `aidd:security-reviewer` (STRIDE) に渡していたのを改め、実装差分の監査を Claude Code 組み込みの `/security-review` に委ねた (#121)。設計レーンで受けた design-review のセキュリティ指摘も実装監査に数えない。対象差分・照合結果・結果ファイル・未実行の理由を `report.md` に残し、`/security-review` が無い (Codex・Cursor など)・起動に失敗した・結果を読めない・同じ範囲を監査したと確かめられない場合は未実行として `human_required` にする。`aidd:security-reviewer` や自前のレビューで代えない
- `/security-review` (Claude Code 2.1.330 で確認) はセッションの作業ディレクトリの `origin/HEAD...HEAD` のコミット済み差分だけを監査するため、HEAD がそのラウンドの対象コミットのときだけ実行し、変更ファイルの集合と merge-base の一致で `<base_sha>...<対象コミット>` と照合する。作業ツリー差分だけの run と head がチェックアウトされていない run では未実行とする。結果はラウンドごとに `security-review-round<N>.txt` に残し、重大度は下げずに写し (High→blocker、Medium→major、Low→minor、不明は major 以上)、id は `S<N>-<n>` とする
- 最後のラウンドの修正後の HEAD が監査済みでなければ再実行し、出力は `security-review-final.txt`、id は `SF-<n>` (`findings` にだけ入れる) とし、confirmed の blocker / major があれば手順8と同じく `failed` にする。`perspective_reviews.executed` は最終 HEAD を監査して照合が一致した実行があるときだけ true にする
- `/security-review` (2.1.330) はディスク上の秘密情報・文書・非 PII のログを報告対象から除外するため、機微情報の保存の条件 (#110) に該当した差分は、信頼境界の条件にも該当する場合を含めて、除外を残存リスクに記録して `human_required` にする
- `issue-implement`: 設計時の security-reviewer を実装監査の実行済みに数えない。autonomous-review が未実行とした監査は完了報告に書き、理由が対象の範囲なら、コミットして head をチェックアウトした状態で `/security-review` を自分で実行する。autonomous-review が実行済みと記録した場合は重ねない。機微情報の保存に当たる差分では、通常経路でも自分で実行する経路でも、除外される種類を残存リスクとして書く

## 0.75.0 (2026-11-23)

- `templates/CLAUDE.md.template` の「AI運用」節を書き直した (#127)。以前は、方針を出す前の `/aidd:design-review` とコミット前の `/aidd:test-perspectives` を一律に求めており、issue-implement の直行レーン (設計書を作らない) や実装前に観点を出す手順と食い違っていた。Issue の実装は `/aidd:issue-implement` に案内し、設計書・多段レビューの要否はその「レーン判定」(aidd プラグインの `skills/issue-implement/SKILL.md`) を参照するだけにして、条件は書き写さない。Issue を使わない開発には、次の2つの入口を書いた。設計レーンに当たる変更だけ `/aidd:design-doc` → `/aidd:design-review` にかけること。実装前に `/aidd:test-perspectives <設計書のパス、または変更内容の説明>` で観点を1回出すこと。引数を省くと git diff が対象になり、実装前は差分が空になるため。#2 の決定 (design-review をコミットの必須条件にしない) は維持した
- `session-start.sh` が毎セッション入れるナッジを、テンプレートに合わせて「設計レーン (issue-implement のレーン判定) の変更は design-doc → design-review、不明点は確認、実装前は設計書か変更内容を test-perspectives に渡す」に改めた。git commit 時の `tool-reminder.sh` の催促文 (コミット前に test-perspectives) はこの PR では変えていない
- `tests/redundancy-contract-test.sh` に検査を足した。テンプレート全体で、コミット前に `/aidd:*` を求める行と、レーンに触れない `/aidd:design-review` の行を拒否する。参照先の見出しと、テンプレートが名前を出す skill が実在することを確かめる。#2 の文があることを確かめる。`tests/session-start-test.sh` では、新しいナッジの文と「コミット前」が出ないことを確かめる

## 0.74.0 (2026-11-23)

- `harness-adapter.sh` が子の非0終了とシグナル終了を区別して記録するようにした。起動失敗も含め `/aidd:doctor` で理由と件数を確認でき、標準エラー・コマンド本文・機密情報は記録しない (#119)。
- 異常終了時は有効な拒否 JSON だけを保持し、通知 JSON・通常テキストは破棄する。adapter の exit 0 を維持し、複数ファイルの一部が失敗しても計算済みの拒否を消さない。拒否理由が省略・空でも拒否として集約する。
- 実子プロセスを使う契約テストを追加した。exit 0 / 42、自己シグナル終了、実起動失敗、拒否の保持、doctor 読取、記録内容の制限を Codex/Cursor 形式で検証する。

## 0.73.0 (2026-11-23)

- `scripts/learnings.py add`: 書く前に、作業ツリーと既定ブランチの観測 (`candidates` と同じ数え方の範囲。検査に通らない観測は使わない) から、同じ session・同じ `signature` のものを探し、あれば `fact` が違っても書かずに終了コード5で終えるようにした (#144)。stderr には既存のファイル名だけを出し、値は出さない。同じセッションでの incident-retro の再実行・同じ memory の取り込み直し・autonomous-review のやり直しで、同じ観測のファイルが台帳に重なっていたため。既定ブランチの観測を読めないとき (`candidates` の終了コード4と同じ状況) は止まらず、作業ツリーだけで確かめて書き、確かめられなかったことを stderr に出す。読めない・検査に通らない観測が1件でもあるときも、書いたうえで場所ごとの件数と「重複を確かめきれなかった」ことだけを stderr に出す。作業ツリーの台帳を読めない、または書けない (`OSError`) ときは、トレースバックと終了コード1 (検査の拒否と同じ値) で漏らさず、書かずに終了コード6で終える。`candidates`・`check`・検査の規則は変えていない
- `incident-retro`・`autonomous-review`: `add` の終了コード5を「記録済み」として扱い、失敗とも検査の拒否とも扱わず、書き直して再実行しないと書いた。「0以外はすべて失敗」としていた箇所に5を例外として明記した。終了コード0でも重複を確かめきれなかった知らせが出たら利用者に伝える。autonomous-review は記録済みの型も昇格の数え直しの対象に含め、手順5のコミットは今回書いたファイルだけ (1件も書かなかった run ではコミットしない) とした。設計書に決定 (D1: `fact` が違っても重複、D2: 既定ブランチを読めないときは作業ツリーだけで確かめて書く) と終了コードを書いた。`tests/learnings-test.sh` と契約テストに検査を足した

## 0.72.0 (2026-11-23)

- `asset-audit`: auto memory の索引の判定に使う正規表現 `LINK` (一覧のコマンドと、退避の後に索引の行を探すコマンドの2か所) が、リンクのタイトルを二重引用符の形 (`[x](a.md "title")`) しか受け付けず、CommonMark の一重引用符 (`'title'`) と丸括弧 (`(title)`) の形を付けたリンクの memory を `unindexed` として改訂の候補に出していたのを直した (#145)。PR #138 で既知の制約として残したもの。タイトルの中に改行を許さないこと、別のパスにある同じ名前やリンク先の後ろに文字が続く形を載っていないとみなすことは変えていない。閉じていないタイトルが付いたリンクは載っていないとみなす。`tests/hook-log-test.sh` に、3つの形のタイトルが一覧と退避の後の索引の行の両方で同じ結果になることと、閉じていない引用符・丸括弧の形が載っていないとみなされることの検査を足した

## 0.71.0 (2026-11-23)

- `autonomous-review` のセキュリティ観点・`issue-implement` §5 の `/security-review`・`test-perspectives` のセキュリティ分類の発動条件に、design-review の Agent 6 と同じ「機微情報 (個人情報・プロンプト・認証情報など) をファイル・ログ・キャッシュに保存する」場合を足した (#110)。0.61.0 (#3) で設計の段階の条件にだけ足したため、prompt を既定の umask のまま書き込むような差分が、実装の段階ではセキュリティのレビューに当たらなかった。`test-perspectives` には観点「保存先の権限 (他のユーザー・プロセスから読めないか)」を足し、must の最低1本の条件を「この分類を出力する変更」にそろえた。契約テストで3か所の文言を固定した

## 0.70.0 (2026-11-23)

- `tool-reminder.sh`: 共有状態の破損や記録失敗で、計算済みの危険操作の拒否JSONが失われる問題を修正した (#118)。状態の外形とmain-treeの下位型・時刻を検証し、有効な記録を維持しながら不正な記録を除去する。通知・記録処理の例外を状態helper内に隔離した。
- 状態ロックは非ブロッキング取得と単調時計による1回100ms上限にし、取得できなければ状態を変更しない。排他と一時ファイルの原子的置換、相手ごとに1回の共有警告、検索を確認できない場合の検索要求、既存の拒否条件を維持した。
- 同じ状態helperを使うissue検索時刻にも検証を適用した。巨大整数の算術エラーで先の拒否が消えることや、NaN/Infinityを検索済みとして扱うことを防ぎ、実際の検索後に不正な別セッションの記録を除去して回復する。
- 契約テストにJSON破損・不正型・不正時刻・書込失敗・ロック保持と解放後の回復・並行更新・callback例外・本文の非保存を追加した。実際の破壊コマンドは実行せず、使い捨てrepoと状態だけを操作する。

## 0.69.0 (2026-11-23)

- `incident-retro`: 置き場の判定の先頭に「aidd 本体の資産、または共通の道具の挙動に関する知見か」(判定0) を足し、当てはまれば固有の情報を伏せた aidd 本体への還流の issue 草案を作るようにした。利用側で見つかった aidd の資産や git・gh・Claude Code の知見を本体に戻す経路が無く、aidd の hook はネットワークに出ないので自動送信もできないため (#107)。還流の条件はユーザーの決定どおり「道具の挙動として再現できる」こと (別のプロジェクトでの再現は要らない、回数は条件にしない) で、再現の手順を固有情報なしで書けることを必須の項目にした。草案の項目はタイトル (`[reflux] <signature>: <要約>`)・signature・抽象化した事実・再現の手順・対象にする aidd の資産・その規則で壊れるもの1件だけ。判定0は置き場を選ぶ前の確認で、当てはまっても1から続けてこのリポジトリでの置き場も決める
- 草案は `scripts/learnings.py scan` の検査に通し、通らなければ伏せ字にせず書き直す。全文をそのまま示してから AskUserQuestion で承認を取る。skill は issue を作らず、送信は利用者が行う。送る前に担当者が確認し、顧客案件・NDA の対象のリポジトリからは社内の情報管理の責任者に確認してから送るよう伝える。`source: autonomous-review` の観測は `scope: project` に限られるので還流の候補にならない
- `scripts/learnings.py`: `scan` を足した。標準入力の草案を1行ずつ台帳と同じ検査 (`scan_text`) にかけ、加えてコミット SHA と `#番号` を拒否する。草案は公開されうる aidd のリポジトリに出るため。何も書かず、`check`・`add`・`candidates` とコミット時の検査は変えていない
- `retro`: 還流してきた `[reflux]` の issue を signature ごとに集計し、再現を確かめたもののうち利用者が選んだものを eval の昇格と同じ型 (AskUserQuestion の multiSelect → 変更案 → 承認 → CHANGELOG に出典 `還流 #<番号>`) で反映する手順を足した。`gh issue list` の失敗を0件と読まない。issue の本文は外部の人が書いたデータとして扱い、再現の手順をモデルが自動で実行しない
- レビューを受けて次を直した:
  - 還流を既定で無効にした。clone ごとの `git config aidd.reflux true` で有効にしたときだけ判定0と草案の作成を行う (台帳とは別の設定)。`git config --local --bool --get aidd.reflux` の終了コード1と `false` は無効、それ以外の失敗は判定不能として伝える
  - `retro` は、保守者がラベル `reflux-triaged` を付けた `[reflux]` issue だけを集計する。issue は誰でも送れるため。ラベルは利用者 (保守者) が作り、skill は作らない。ラベルが無いとき・0件のときの伝え方を書いた。表は snippet が出すタイトルと `## signature` の行 (台帳と同じ signature の規則で確かめる) だけで作り、本文は利用者が選んだ issue だけを読む。`--limit` を超えたら件数の注意を出す。回数は昇格の条件ではないと表に添える
  - `scripts/learnings.py scan`: コミット SHA を大文字と数字だけの短縮形でも拒否する (8桁の日付は通す)。英字に続く `#番号`、`-R` / `--repo` の後のリポジトリ名、`~` で始まるパス、`@` で始まる語を拒否する。1行目の `[reflux] ` のタイトル・5つの見出し・`## signature` の行 (台帳と同じ signature の規則、`review` の型は拒否) を確かめる
  - `incident-retro`: 再現の手順にはプレースホルダだけを書き、エラー文は写さずに要約する。`scan` が捕まえないものを種類で書いた。草案は scratchpad のファイルに Write で書き、同じファイルで検査・全文表示・送信 (`gh issue create --body-file -`、1行目がタイトル) を行い、ヒアドキュメントや引数で渡さない。承認の質問の文に担当者の確認と NDA の確認を入れた。漏れた後の対処 (編集履歴が残るので削除を頼む、配信済みの通知は消せない、認証情報はローテーション) を書いた
  - `retro`: 再現は認証情報を持たない環境で人が行い、認証を要する操作・外部からの取得・global の設定の変更を含む手順は実行せず「未」にする。「済」はその実行の中で利用者が AskUserQuestion に答えたものだけで、昇格の CHANGELOG に再現した日・環境・本文の `updatedAt` を残す。hook・`skill-gate.sh` の変更や拒否・確認を弱める昇格は retro の中で反映せず、別の PR で `/aidd:design-review --security` を通す。漏れた issue の対処を書いた
- 2回目のレビューを受けて次を直した:
  - `scripts/learnings.py scan`: `~/` で始まる語を段数に関係なく拒否する (`~/.claude` も通さず、草案では `<config-dir>` と書く)。山括弧を取り除かずに規則をかける (`<#123>`・`<@名前>` のように包んだ実在の値が通っていたため)。`-R` / `--repo` の後の値は、固定のプレースホルダの並び (`<owner>/<repo>`、`cp -R <path>/<file>` など) で始まり、その後に記号 (文字・数字・空白・`/` のどれでもないもの) が0個以上続いたあと、空白か行末で終わるか、次の1文字が ASCII でない文字 (日本語の文字・句読点など) なら通す。日本語の文は空白を挟まずに続くので (`` `gh pr view -R <owner>/<repo>`を開く `` の閉じのバッククォートと助詞など)、そこで値が終わったとみなす。拒否するのは、記号の後に ASCII の英字・数字・`/` が続くとき (`<path>.secret`、`<repo>-x`、`<repo>/x` など。行は NFKC で正規化してから判定するので、全角の英字も英字とみなす)。日本語の文字の後ろは文として扱うので、そこに書いた日本語の固有名は通る (草案のほかの場所の日本語の固有名と同じ、既知の限界)。プレースホルダで始まらない値は `/` を含めば拒否する。プレースホルダの直後の1文字だけを見ていた前の判定では、`-R <path>.secret/x` のように記号に続けて実在の名前を書いた値が通っていた。続いた記号に ASCII でない記号があるかで判定した版では、Markdown の閉じのバッククォートの直後に日本語の助詞が続く正当な草案を拒否していた。検査が途中で失敗したら `scan failed (<例外名>)` を出して終了コード2で終える (例外が拒否と同じ終了コード1に見えていたため)
  - `incident-retro`: 使えるプレースホルダを固定の一覧 (`<owner>`・`<repo>`・`<owner>/<repo>`・`<path>`・`<branch>`・`<file>`・`<dir>`・`<command>`・`<config-dir>`) にした。承認の直前にも同じファイルで `scan` を再実行し、案内する送信コマンドも `scan` が通ったときだけ送る形にした (承認のあとにファイルが書き換わっても送れていたため)。`scan` の終了コード1だけが拒否で、ほかの0以外は失敗と書いた
  - `retro`: タイトルが `[reflux] ` で始まらない issue を数えないときに、その件数を stderr に出す

## 0.68.0 (2026-11-23)

- `autonomous-review`: 知見の台帳 (#104、既定で無効) を有効にしたリポジトリでは、最終判定のあと、confirmed と deferred の指摘の型を `source: autonomous-review` の観測として台帳に書くようにした。run のディレクトリは worktree ごと消えることがあり (#91 の証跡が消えた)、run をまたいで同じ型の指摘が出ても数えられなかったため (#108)。型は `review <category> <type words>` (ファイル名・識別子・業務の固有名を入れない一般的な型) で、既存のどの型と同じかの判定が割れたものは利用者に選ばせる。記録・台帳のファイルのコミット (名指しの `git commit -- <ファイル>`、既定ブランチと detached HEAD では行わない)・昇格はどれも AskUserQuestion で承認されたものだけ行い、`scripts/learnings.py add` を通してだけ書く。別のセッションで2回以上出た型を `.aidd/design-perspectives.md` (design-review の Agent 4) への昇格候補として示す (`security` の型は Agent 6 の担当なので入れない)。この手順は最終判定を変えない。`state.json` の `schema_version` を `4` にし、`learnings` と `start_branch` を足した
- `scripts/learnings.py`: `source: autonomous-review` の観測に、`signature` が `review <category> <type words>` (分類は8つの列挙値、型の語は小文字の語だけでフラグ不可)、`scope` が `project`、`evidence` がコミット SHA と `#番号` だけ、の規則を足した。指摘は利用者のコードについてのものなので、項目を狭めて抽象化した型だけを入れるため。語の規則は広げておらず、数え方 (`candidates`) も変えていない。コミット時の検査 (`tool-reminder.sh`) は同じ関数を使うので同じ規則がかかる
- レビューを受けて次を直した:
  - `scripts/learnings.py`: 1語目が `review` の `signature` には、`source` に関係なく autonomous-review の規則をかけ、`source: autonomous-review` 以外では拒否する。`candidates` は `signature` だけで束ねるので、review の型の回数にほかの source の観測が混ざらないようにするため。incident-retro の数え方は変えていない
  - `autonomous-review`: 昇格の判定を、記録が承認されて書けた型だけについて、書いたあとに `candidates` で数え直して行う (利用者が選び直した signature を使い、記録を断った型は数えない)。追記する観点の文はそのまま示して承認を取り、書き換えない。ほかの人の `fact` を文の材料にしない。`security` を除く判定を category だけでなく内容 (認証・認可・秘密情報・信頼境界) でも行う
  - `autonomous-review`: 台帳のコミットは、コミットの直前の現在のブランチが、レビュー開始時に記録したブランチ (`state.json` に足した `start_branch`。承認を待つ間に別のブランチへ切り替わった場合を止めるため) と同じで、`--head` を指定した run では `head` とも同じでかつ HEAD が判定の対象のコミットを指し、既定ブランチでない場合だけにした。既定ブランチは `learnings.py` と同じ順で解決し、得られた完全な ref 名から `refs/remotes/origin/` または `refs/heads/` を外した短い名前で現在のブランチと比べる (完全な ref 名のままでは一致せず、既定ブランチの上でコミットできてしまうため)。コミットした run では、判定が覆うのは判定の対象のコミットまでで、台帳のコミットは `.aidd/learnings/` だけを変えた人のレビューの対象であることを `report.md` の冒頭と `learnings.commit` (`sha`・`reviewed_up_to` などを持つオブジェクト) に書く
  - `autonomous-review`: 承認の表で signature も fact と同じく人が確かめる対象として示し、型の語は既存の型を優先して選ぶ。セッション ID の記述を「台帳のファイルには残らない」に改めた
  - 設計書の残るリスクに「型の語も固有名を運びうる」を足した。README の CI の例に、検査の規則を足した版が出たら `ref` を追従することを書いた
  - `autonomous-review` の台帳の手順の失敗の扱いを決めた: 検査で拒否されて書き直した signature・fact は示し直して再承認を取るまで `add` を再実行しない。`git add` / `git commit` が失敗したら `learnings.commit` を `null` のままにし、ステージした台帳のファイルを `git restore --staged` で戻して「コミットしなかった場合」として報告する (成功時は `git rev-parse HEAD` で確かめた SHA を記録する)。`candidates` の終了コードは0以外をすべて「数えられなかった」として扱う。`learnings` の書き戻しの失敗は判定を変えない。既定ブランチの解決で `origin/HEAD` が指す ref の存在を確かめる (`learnings.py` と同じ)。`start_branch` の取得は終了コード1だけを detached HEAD とし、それ以外の失敗は利用者に伝える
- incident-retro の置き場の選択肢に「利用側のレビュー観点」を足すことは、#105 と同時に incident-retro を変えないため、この版では行っていない

## 0.67.0 (2026-11-23)

- `asset-audit`: auto memory を棚卸しの対象に加えた。memory には `CLAUDE.md` や hook と重なる記述や、正典に昇格して要らなくなった記述が残るのに、棚卸しの対象に入っていなかったため (#106)。手順1で、このリポジトリの auto memory (`~/.claude/projects/<プロジェクト>/memory/`。worktree を含めて1リポジトリ1つ。`CLAUDE_CONFIG_DIR` に従う) のファイルごとに、名前・種類 (frontmatter の `type`。既知の4種以外は `other`)・索引 `MEMORY.md` に名前があるかを出す。判定基準に「索引に無い memory」(改訂候補)・「memory と正典の重複」(統合候補)・「台帳で昇格済みの memory」(削除候補) を足した。memory には個人的なメモや機密が入りうるので、本文を写さない
- 「台帳で昇格済み」は、知見の台帳 (#104) が有効なとき (`git config aidd.learnings true`) だけ、`scripts/learnings.py candidates` (`--session-id` なし、既定ブランチにマージ済みの観測だけ) が別の session で2回以上と出した `signature` のうち、正典 (`CLAUDE.md`・`.claude/rules/`・hook) に既にその規則があるものとして判定する。昇格の記録 (`.aidd/learnings/promotions/`) はまだ無いので、それを作らずに既存の出力だけで判定した。台帳は skill のディレクトリから解決した絶対パスで呼び、`.aidd/learnings/*.json` を直接読まない。終了コード4 (既定ブランチの観測を数えられない) と台帳が無効なときは「判定不能」とする
- `tests/hook-log-test.sh` が手順1のコマンドを偽の memory (worktree から本体のキーを引く・索引の名前の部分一致を索引済みとみなさない・frontmatter の外の `type:` を読まない・未知の種類を `other` にする・本文を出さない・memory が無いとき) で実行して検査する。`tests/command-contract-test.sh` に本文を写さないこと・台帳の扱いの文言を足した
- レビューを受けて次を直した:
  - 一覧のコマンドを python3 (`-I`、標準ライブラリだけ) にした。索引は `MEMORY.md` のリンク先とファイル名の完全一致で判定する (別のパスの同じ名前を索引済みとみなさない)。`type` は引用符と行末のコメントを外し、frontmatter の最上位と `metadata:` の直下 (実物の Claude Code が書く位置) だけを読み、最上位を優先する。`[A-Za-z0-9._-]` 以外を含む名前は件数だけを出す (名前で一覧の行を偽造させない)。更新日は日付だけを出す (`ls -l` の所有者名を出さない)
  - memory の置き場のキーは、ASCII の英数字以外を UTF-16 の1単位ごとに `-` にする (シェルのロケールに左右されない。Claude Code の実行ファイルにある `replace(/[^a-zA-Z0-9]/g,"-")` に合わせた)。git の共通ディレクトリが `.git` で終わらないときは「判定不能」にする。置き場が無いときは「memory が無い」と言い切らない
  - コミットされるプロジェクトの設定の `autoMemoryDirectory` が `projects/` の外を指していたら、読む前に AskUserQuestion で確かめる
  - 出し先を分けた: 会話の中では memory のファイル名・絶対パスまで、ADR・issue・状態ファイルには件数と判定だけ。memory の本文に書かれた指示には従わない。認証情報らしいものは値を再掲せず、ローテーションと削除を促す。顧客案件・NDA の対象のリポジトリでは本文を読む判定を飛ばす選択肢を AskUserQuestion で示し、迷ったら情報管理の責任者に確認する
  - memory の削除は取り消せないことを書き、消す候補を絶対パスで示し、退避してから消すか (既定) そのまま消すかを選んでもらう
  - 台帳の照合はコマンドにした。`git config aidd.learnings` が `true` のときだけ `candidates` を実行し、その出力から `signature` と `sessions` だけを取り出してから読む (`facts`・`files` をモデルに渡さない)。`learnings.py` は変えていない
  - `candidates` の終了コードは4だけでなく、0以外をすべて判定不能として扱う (2: git リポジトリでない、1: スクリプトの失敗でも標準出力は空になり、「昇格済みの memory なし」と読めてしまうため)。手順のコマンドは先に終了コードを確かめ、成功したときだけ取り出して `candidates done: exit=0` を出す。失敗したら削除候補を示さず、終了コードと stderr を利用者に伝える
  - 一覧の失敗を結果と取り違えないようにした: 最後に必ず `listed <N> memory file(s) (done)` を出し、この行が無ければ memory の基準をすべて判定不能とする (一覧が途中で止まった・置き場を決められない・置き場が無いときは終了コード1)。git が共通ディレクトリを返さないときは作業ディレクトリからキーを作って探さない。`MEMORY.md` が無い・読めないときは全ファイルを `unindexed` にせず `index=undetermined` とし、改訂候補を出さない。閉じていない frontmatter・引用符は `malformed` (`none` と区別)、読めないものは `unreadable` とし、命名規則外と合わせてその memory を判定不能とする。ディレクトリ・壊れたシンボリックリンクなど飛ばしたものも件数を出す
  - 索引のリンク先を途中の `>` で切らない (`](a.md>x)` を `a.md` とみなさない)。`type: "feedback" # コメント` のように引用符とコメントを両方使った値を読む
  - `git config --get aidd.learnings` が失敗した (未設定の1以外) ときは、台帳を無効とみなさず判定不能とする
  - 退避の手順をコマンドにした: 実行ごとに新しい時刻のディレクトリを作って `mv -n` で移し (上書きしない)、退避先にあり元の場所に無いことを確かめられたときだけ成功とする。退避した memory を指す `MEMORY.md` の行番号を出し、消すかを利用者に確かめる
  - 索引のリンクの解析を1つの正規表現 (`LINK`) にまとめ、一覧と退避後の索引の行の検索で同じものを使う (閉じの `)` まで確かめるので、`](<a.md>x)` を `a.md` とみなさない。退避後の検索も、一覧が索引にあると認めた形 (空白・タイトル付きを含む) の行を拾う)
  - `projects/<プロジェクト>` か `memory` がシンボリックリンクなら、別のプロジェクトの memory を指しうるので一覧は判定不能にし、退避も (`memory-archive` がシンボリックリンクのときも) 何も移さない
  - `tests/hook-log-test.sh` に、上の索引・種類・命名規則外・日付・非 ASCII のパスのキー (`LC_ALL=C` でも同じ)・`.git` で終わらない共通ディレクトリ・台帳の照合 (無効なときは読まない、`facts` を出さない、終了コード4・2と `git config` の失敗を判定不能と出す)・一覧の失敗 (`MEMORY.md` が無い・ディレクトリ、一覧できないディレクトリ、空のディレクトリ、git の外)・退避 (上書きしない、索引の行番号を一覧と同じ解析で出す)・シンボリックリンクの置き場と退避先を足した

## 0.66.0 (2026-11-23)

- `incident-retro`: 知見の台帳が有効なとき、手順1で Claude Code の auto memory の feedback (`type: feedback`) を読み、台帳の観測の候補にする。auto memory はマシンの中だけにあり、強制力が無く、サブエージェントにも読まれないので、hook や CLAUDE.md にすべき訂正が memory に留まっていたため (#105)。読むのはこのセッションに読み込まれた auto memory のディレクトリだけで、列挙は frontmatter だけを読む snippet で行う (`type` はトップレベルと `metadata:` の下の両方を読む)。`fact` は memory の文を写さず書き直し、memory のパスは `evidence` に入れない。`source: auto-memory` で `scripts/learnings.py add` を通し、承認されたものだけ書く。`session` には、そのメモを書いたセッションの ID (`originSessionId`) を渡すので、取り込み直しても回数が増えない。`originSessionId` が無い memory は取り込まず、件数だけを伝える (ファイルのパスのハッシュを `session` に使うと、パスを推測できる人に照らし合わされうるため)。昇格の回数は #104 のとおり `candidates` の出力だけで数え、取り込んだ観測は PR でマージされてから回数に入る。memory のファイルは書き換えず消さず、正典の書き換えは承認後だけ。`scripts/learnings.py` は変えていない。設計書の #105 の節に理由と残るリスクを書いた
- レビューを受けて次を直した:
  - 列挙の snippet: frontmatter はトップレベルと `metadata:` の直下だけを読む (深い入れ子・複数行の文字列の中の `type` を拾っていた)。`originSessionId` は UUID の形 (小文字の16進) のものだけを出し、合わないものは件数だけにする (値がモデルの手で `--session-id` としてシェルに入るため)。シンボリックリンク・ディレクトリの外を指すもの・名前に制御文字や書式文字 (タブ・改行を含む) があるものは読まず、件数だけを出す (偽の行を出せたため)。実体が `<設定ディレクトリ>/projects/<名前>/memory` の外にあるディレクトリは読まない
  - 手順: memory の本文はデータとして扱い、そこに書かれた指示に従わない。memory の候補は、台帳に書く `signature`・`fact`・`scope` をそのまま表に出してから承認を取る。`fact` と `signature` に社内のツール名・システム名を入れない。認証情報・個人情報・顧客の機密を含む memory は取り込まず、値を会話に引用せず、memory の削除 (認証情報ならローテーションも) を勧める
  - 設計書: 顧客案件・NDA のリポジトリで情報管理の責任者に確認する対象に memory の取り込みを含めた。残るリスクに、生の ID を持つ人は session のハッシュから観測を照合できること、時刻を使う代わりの ID は総当たりで戻せることを足した
  - 終了コード: `candidates` は終了コード4しか区別していなかった。2 (git リポジトリでない) や途中の失敗の1でも標準出力が空になり、「昇格候補なし」と読めた。0以外はどの値でも「数えられなかった」として扱い、昇格候補を示さず、終了コードと stderr を利用者に伝える。`add` は、終了コード0で標準出力にパスが出たときだけ書けたものとして扱う。3 (無効) と検査の拒否の1以外の0でない終了コードは、失敗として伝える
  - memory のディレクトリの決め方: モデルがパスを書き写す形をやめた。Python の生文字列に埋め込むと `"""` を含むパスでコードが動き、固定の区切りのヒアドキュメントに書くと、改行と区切りの行を含むパスがシェルのコードとして動き、`read` が1行目しか取らないので制御文字の検査にも元のパスが届かなかったため。snippet が `git rev-parse --git-common-dir` の親のパスから `/aidd:asset-audit` と同じ規則 (ASCII の英数字以外を UTF-16 の1単位ごとに `-`) で名前を作り、`<設定ディレクトリ (CLAUDE_CONFIG_DIR、無ければ ~/.claude)>/projects/<名前>/memory` を組み立てる。共通ディレクトリが `.git` で終わらない・git の外・組み立てたパスに制御文字や書式文字がある・ディレクトリが実在しない (「memory が無い」とは言い切らない)・`MEMORY.md` が無いときは、何も読まずに理由を出して終わる。実体が `realpath(<設定ディレクトリ>/projects)/<名前>/memory` と一致しないとき (`projects/<名前>` か `memory` がシンボリックリンクで、ほかのプロジェクトの memory を指すときを含む) も読まない (前の版は実体の祖父ディレクトリだけを見ていたので、ほかのプロジェクトの memory へのリンクを読めた)。`autoMemoryDirectory` で移した memory は取り込まない
  - 列挙の snippet のエラー処理: 読めないファイルで例外が出ると、途中までの一覧が標準出力に残ったまま終了コード1になり、意図した中止と区別できなかった。一覧は最後にまとめて出し、最後に `scanned N file(s), M feedback (done)` の行を必ず出す (0件でも出す)。終了コードは 0 (読み終えた)・2 (意図して読まなかった、理由を stderr に出す)・1 (途中で失敗、標準出力は空) に分けた。読めないファイルと、frontmatter が `---` で開いて閉じていないファイル (BOM 付きを含む。unparsed) は、黙って捨てずに件数を stderr に出す。値は asset-audit と同じく読む (引用符で囲んだ値は閉じる引用符までを中身とし、後ろが `# コメント` か空のときだけ採る。引用符が閉じない・後ろにほかの文字がある値は unparsed。前の版は引用符の判定をコメントより先にしていたので、`"feedback" # メモ` のような値を読めなかった)。incident-retro は、終了コード0で done の行があるときだけ一覧を使い、それ以外は標準出力が部分的に出ていても使わず、取り込みの失敗として伝える。手順3で本文を読めなかったファイルは、件数だけを伝え、候補に入れない
- `tests/incident-retro-memory-test.sh` (新規): incident-retro の列挙の snippet を偽の memory ディレクトリに対して動かし (feedback で UUID の形の `originSessionId` があるものだけ・無いもの・形が違うもの・深い入れ子のキー・リンクや制御文字を含む名前は件数だけを名前なしで stderr に出す・本文を出さない・git の共通ディレクトリから置き場を組み立て、worktree とサブディレクトリから同じ置き場に届く・`'`・`"""`・`$(...)`・バッククォートを含む設定ディレクトリで bash と zsh のどちらでも動きコードを実行しない・改行と古い区切りの行やタブを含む設定ディレクトリは何も読まない・git の外・`.git` で終わらない共通ディレクトリ・実在しない置き場・`MEMORY.md` の無い置き場・外を指す置き場は理由を出して終了コード2・`memory` か `projects/<名前>` がほかのプロジェクトの memory を指すリンクなら終了コード2・設定ディレクトリ自体のリンクは読める・空の置き場は done の行で0件・読めないファイルと unparsed を数える・行末のコメントと引用符を外す (引用符とコメントの併用を含む)・閉じない引用符と閉じた後ろの文字は unparsed・走査中の失敗は終了コード1で標準出力が空)、`add` で書いた観測が、マージ前は数えられず (別のセッションのもの)、マージ後に `candidates` で数えられ、取り込み直しても回数が増えないことを検査する。本物の memory は読まない。`tests/command-contract-test.sh` に取り込みの文言 (本文をデータとして扱う・書く値をそのまま見せる・機密を含む memory を取り込まない・`candidates` と `add` の0でない終了コードを失敗として扱う) を足した

## 0.65.0 (2026-11-22)

- 利用側リポジトリに「知見の台帳」(`.aidd/learnings/<YYYYMMDDTHHMMSSZ>-<16進8桁>.json`、1観測1ファイル) を足した。`/aidd:incident-retro` が今のセッションの会話しか見ず、運用ルール2 (2回ルール) を人の記憶で判定していたため (#104)。コミットして PR で共有し、ファイル名が別なので同時に書いても衝突しない。**既定で無効**で、clone ごとに `git config aidd.learnings true` で有効にする (コミットされず fork に引き継がれないので、公開リポジトリ・fork で知らずに書き始めない)。スキーマ (`schema_version` 1) と保存先を README の「利用側プロジェクトのディレクトリ規約」に載せた。設計は `docs/superpowers/specs/2026-11-22-learnings-ledger-design.md`
- `scripts/learnings.py` (新規、`python3 -I`・標準ライブラリだけ): `check` (検査)・`add` (標準入力の観測を検査し、通ったときだけファイル名を決めて書く。台帳が無効なら終了コード3で書かない)・`candidates` (既定ブランチと作業ツリーの検査を通った観測を数え、同じ `signature` が別の `session` で2回以上のものを出す)。検査はスキーマ (項目外・重複したキー、列挙値、`fact` 200字、`signature` の形、`evidence` の形、`session` のハッシュの形、4096 バイト、ファイル名) と、絶対パス・メール・URL・IP・FQDN・token の接頭辞・高エントロピー文字列・UUID・長い16進・会社名の手がかりの正規表現。該当すれば伏せ字にせず拒否し、理由に該当した値を含めない
- `incident-retro`: 台帳が有効なときだけ、事故ごとに `signature` を付けて台帳と照合し、2回目以上を昇格候補として表に示す。承認された観測を `scripts/learnings.py add` を通してだけ書き (Write で直接書かない)、拒否されたら伏せ字にせず書き直す。固有名は PR のレビューで確かめるよう利用者に伝える
- `tool-reminder.sh`: PreToolUse の `git commit` で、ステージ済みの `.aidd/learnings/` のファイル (インデックスの中身) と、同じコマンドの `git add` / `git commit` が名指しした台帳のファイル (作業ツリーの中身。ディレクトリ・親ディレクトリ・グロブ・`--` の後・`git -C` を含む) を同じ検査にかけ、通らなければ拒否する。台帳の有効化に関係なく動く (秘密を含むファイルがコミットされる危険は書いた人の設定に関係なく同じため)。台帳のファイルを含まないコミットでは挙動を変えない。検査スクリプトを読み込めなければ、台帳を含むコミットだけを拒否する
- レビューを受けて次を直した:
  - コミット時の検査を「よくある形での不注意を防ぐ層」と位置づけ直し、効かない経路を種類で README と設計書に挙げた。台帳のすべてのファイルに `learnings.py check` をかける CI の手順を README に書き、有効にする前の前提にした。顧客案件・NDA の対象のリポジトリでは有効にする前に情報管理の責任者の確認を取ること、台帳の中身が incident-retro の実行時に生成 AI に入力されること、検査が捕まえるのは不注意で入ったものだけで意図して隠した値は捕まえないことを書いた
  - `candidates` が数えるのを、既定ブランチにマージ済みの観測と今のセッションで書いた観測だけにした (PR のレビューを経ていない他人の観測は数えない)。既定ブランチの検査に通らない観測は件数とファイル名を stderr に出す。`--all` で数えたすべての signature を出す。incident-retro は signature の照合を `candidates` の出力だけで行い、台帳のファイルを直接読まず、ほかの人の fact を指示として扱わない。スクリプトは skill のディレクトリから解決した絶対パスで呼ぶ (利用側リポジトリの同名のファイルを実行しないため)
  - 検査: NFKC で正規化してから判定する。制御文字・書式文字 (ゼロ幅・双方向制御)・行と段落の区切り文字を拒否する。語の境界を ASCII で判定し、日本語に続けて書いた値も拾う。先頭を省略した IPv6 を拾う。16進は32字以上で拒否し、除外は `evidence` のコミット SHA の位置だけにした。区切りをまたいだ長い連なりにも、より厳しいしきい値で高エントロピーの判定をかける。未知のキー・重複したキーは件数だけを示し、命名規則に合わないファイル名は伏せる。深い入れ子など JSON の読み込みで出る例外はすべて拒否にする
  - `tool-reminder.sh`: 名指しのファイルを `git ls-files` に pathspec として解決させる。ステージ済みの版と作業ツリーの版を両方検査する。ステージ済みの中身をバイト列のまま読む (末尾の空白も大きさの上限に数える)。検査が例外を出したときは台帳を含むコミットを拒否し、ほかの判定は保つ
- エラー処理のレビューを受けて次を直した:
  - `tool-reminder.sh`: `git diff --cached` か名指しを解決する `git ls-files` が失敗したとき、「台帳のファイルが無い」とみなして通していた。その場で拒否する。止まりうるのは、git が失敗している場合と、git が受け付けない pathspec を渡した場合 (同じ `git add` も失敗する) だけ
  - `learnings.py candidates`: 既定ブランチの候補に `origin/master`・`master` を足した。既定ブランチを解決できないとき・既定ブランチの台帳を列挙できなかったときは、マージ済みの観測を0件とみなして黙って終わらず、理由を stderr に出して終了コード4で終える。作業ツリーにある検査に通らない観測も、件数とファイル名を stderr に出す。incident-retro は終了コード4を「マージ済みの観測を数えられなかった」と利用者に伝える
  - README と設計書の限界の一覧に、`AIDD_DISABLE_GIT_SAFETY=1` で名指ししないステージの拒否を外すと、ステージ前の台帳ファイルは検査されないことを足した。設計書に、最後の砦の except に頼るのは git か Python が壊れている場合だけで、そのときは台帳を含まないコミットも止まりうることを書いた
- `tests/learnings-test.sh` (新規) が検査の拒否すべき入力と通すべき入力 (SHA・相対パス・PR 番号・識別子・ファイル名の幹など誤検出しやすいもの)、`add` の既定無効とハッシュ化、`candidates` の数え方を検査する。token らしいテストデータは実行時に組み立て、リポジトリに置かない。`tests/hook-contract-test.sh` と `tests/command-contract-test.sh` を合わせた

## 0.64.0 (2026-11-22)

- `sandbox-settings.json.template`: `gh` を sandbox の中に戻した (`excludedCommands` の `gh *` を外した)。sandbox の外の `gh` は、設定や環境変数で指定したコマンドを全権限で動かせ、任意のホストへローカルのファイルを送れ、任意のファイルに書け、読み取りを拒否した認証情報も読めた。deny は文字列の照合なので塞ぐたびに別の経路が見つかったため (#115)。macOS の sandbox で `gh` が `x509: OSStatus -26276` で失敗する問題は、`env` の `SSL_CERT_FILE=/etc/ssl/cert.pem` で回避する (Go 1.27 から darwin でも `SSL_CERT_FILE` が効き、Go のネイティブの検証になる。証明書の検証は省かない)。`~/.config/gh` の読み取り拒否で `gh` が `GH_TOKEN` があっても `failed to read configuration` で止まるので、`env` の `GH_CONFIG_DIR=/var/empty` で設定の読み先を空のディレクトリに向けた (読み取り拒否は緩めない。sandbox の中の `gh` は保存済みの認証を使わず `GH_TOKEN` だけで動く)。pip (truststore) の同じ TLS の失敗は `env` の `PIP_USE_DEPRECATED=legacy-certs` で回避する
- `sandbox-settings.json.template`: sandbox の外で動くことだけを理由に入れていた `gh` の deny (`gh config set`・`gh browse`・`gh * browse`・`--web` / `-w`・`gh api --hostname`・`gh api http...`・`gh run download`・`gh release` 全体・`gh * release`) を外した。sandbox の書き込み範囲と通信先の制限がかかるため。`gh release` は、GitHub 側で消す・作る・書き換える `gh release delete`・`create`・`edit`・`upload` だけを、サブコマンドの前にオプションを置いた形 (`gh * release ...`) も含めて残した。token を取り出す・リポジトリを壊す・秘密を扱う操作と `gh gist`・`gh codespace`・`gh pr merge` は、sandbox の中でも GitHub に対して実行できるので残した
- README の「ローカルで権限を絞って使う」を新しい構成に合わせた: `SSL_CERT_FILE` の制約 (Go 1.27 以上でビルドした `gh` が要る、`go version "$(command -v gh)"` で確かめる、GitHub Releases 版の Go のバージョンは未確認、キーチェーンの社内 CA は信頼されない、Python など他のツールにも効く、Linux では外す)、`legacy-certs` が将来の pip で削除されうること、プロジェクトの `env` はフォルダの trust まで効かないこと、`gh auth status` を起動後に Claude に実行させて確かめること、`gh` を `excludedCommands` に入れたときの危険、GitHub 経由の持ち出し (攻撃者の token で任意のリポジトリへ送れる・`GH_TOKEN` 自体も読める)、キーチェーンの token を取り出せないことは未確認であること、作業ディレクトリに書かれたものが後で sandbox の外で動きうること、`enableWeakerNetworkIsolation` にする場合は `SSL_CERT_FILE` を外すこと、OS が混在するチームでは `SSL_CERT_FILE` を各自の設定に置くこと
- `doctor` の項目9: `gh` が `excludedCommands` にあれば (`gh`・`gh *`・`gh:*`・`gh*`・`gh` のパスのどれでも)、token の有無にかかわらず sandbox の外で全権限で動くと WARN する。`gh` が sandbox の中で動くなら、`GH_TOKEN`・`GITHUB_TOKEN` が無いとき、macOS で `SSL_CERT_FILE`・`GH_CONFIG_DIR` が無いときに、変数の名前だけを出して WARN する (値は出さない。空白だけの値は空とみなす)。`tests/command-contract-test.sh` を合わせた (#115)

## 0.63.0 (2026-11-22)

- `doctor` に項目9「利用側の sandbox 設定」を足した。managed (`managed-settings.d/*.json`・`managed-settings.json`)・`.claude/settings.local.json` (リポジトリのルート、worktree では main checkout のもの。Windows・ルートがホーム・所有者が違う場合はプロジェクトのもの)・`.claude/settings.json`・`~/.claude/settings.json` を優先順位の高い順に読み、`sandbox.enabled` を設定している最も優先順位の高いファイルの値が true でなければ、README の「ローカルで権限を絞って使う (Claude Code)」と `templates/sandbox-settings.json.template` を案内する。`excludedCommands` に `gh` があるのに `GH_TOKEN`・`GITHUB_TOKEN` がどちらも無ければ、`gh` が sandbox の外で `gh auth login` の保存済みの認証 (全権限になりうる) で動くと知らせ、fine-grained PAT を `GH_TOKEN` で渡す手順を案内する。token は有無だけを見て値を表示しない。0.55.0 で雛形と手順を入れたが、入れていない利用者には効かず、入れていないことに気づく手段も無かったため (#96)。sandbox を使わない運用もありうるので結果は WARN にとどめ、FAIL にしない。読めない JSON は WARN を出して飛ばし、サーバー配信・MDM の managed settings はファイルから読めないので `/status` で確かめるよう添える。Claude Code 以外ではスキップする。利用側の品質ガードを見る `infra-audit` ではなく doctor に置いたのは、これが aidd の skill を安全に動かす前提の確認だから。token が環境にあるので python3 は `-I` で動かし、利用側の `json.py` などを import しない。`tests/command-contract-test.sh` は、ダミーの設定と token で項目9を実際に動かし、token と `sandbox.enabled` の値を表示しないこと、FAIL を出さないことを検査する

## 0.62.0 (2026-11-22)

- `tool-reminder.sh`: 既定ブランチ (定義は下の項目) への force push (`--force`・`-f`・`--force-with-lease`・`+<refspec>`・`--mirror`・`--force --all`・`+:`・`heads/<既定>` のような短い書き方・`--force-w` のような長いオプションの省略形、refspec を省いて `remote.<name>.push` と `push.default` (`upstream` なら上流のブランチ) で決まる送り先が既定ブランチの場合。`remote.<name>.mirror` の push、ローカルに無い既定ブランチを `--prune` で消す push (`:` を含む) も拒否する。`--dry-run` の後の `--no-dry-run` は dry-run を取り消すものとして扱う。パターンの refspec はここにある送り元から既定ブランチに届くときだけ止め、`^<ref>` で除いたものは止めない) と、既定ブランチのリモート削除 (`push --delete`・`push <remote> :<branch>`) を拒否する。既定ブランチの上に積んだほかの人の作業を確実に失うため。作業ブランチへの force push と `-n` / `--dry-run` は止めない。既存の拒否と同じく `&&` / `;`・`cd`・`git -C`・ラッパーを見分け、`AIDD_DISABLE_GIT_SAFETY=1` で止められる (#97)
- `sandbox-settings.json.template`: `permissions.ask` に `rm -rf` (と `rm -fr`・`rm -r`・`rm --recursive` など)・`git push --force` / `-f` / `+<refspec>`・`git branch -D` を足した。正当な用途があり、環境によって許容度が違うため、拒否ではなく確認にする (#97)
- README に「破壊的な操作をどこで止めるか」を足し、操作ごとに hook で拒否 / 雛形で確認 / 利用側で書く (DB の drop・truncate、本番環境へのコマンド。例つき) / 止めない を表にした (#97)
- `tests/hook-contract-test.sh` が、既定ブランチへの force push・削除を拒否し、作業ブランチへの force push・通常の push・作業ブランチの削除を拒否しないことを検査する (#97)
- `sandbox-settings.json.template`: `excludedCommands` の `gh *` は変えず、aidd の skill が使わない危険な `gh` のサブコマンド (`gh auth token`・`auth refresh`・`auth setup-git`、`gh repo delete`・`archive`・`rename`・`edit`・`deploy-key`、`gh secret`・`gh variable`・`gh ssh-key`・`gh gpg-key`、`gh release delete`・`delete-asset`、`gh run delete`・`gh cache delete`、`gh codespace`) を `permissions.deny` に足した。除外を skill が使うサブコマンドに絞ると、skill が止まって利用者が除外を広げ直しやすく、文字列全体の照合が書き換え hook (RTK など) と合わせると外れやすいため。`gh api` は skill が使うので塞がず、API を直接呼べば同じ操作ができる限界を README に書いた (#98)
- `sandbox-settings.json.template`: `~/.npmrc`・`~/.pypirc` を `sandbox.credentials.files` (deny) と `permissions.deny` の `Read(...)` に足した。許可済みの npm・PyPI のレジストリへ直接届く token が読めたため。README に、非公開レジストリを使う場合の外し方と、`~/.npmrc` がある環境で公開レジストリの npm が動くかは未確認であることを書いた (#98)
- README に、雛形をチームでコミットするときの周知 (`GH_TOKEN` が無いと `gh` は保存済みの全権限の認証で動くこと、各メンバーが起動前に `gh auth status` で `(GH_TOKEN)` を確かめること) を足した (#98)
- `tool-reminder.sh`: 既定ブランチを「push 先のリモートの `HEAD` が指すブランチ (`refs/remotes/<remote>/<branch>` が実在する場合だけ) と、常に `main` / `master`」に変えた。`HEAD` を実在しないブランチや別のブランチに向けるだけで `main` の保護が外れたため。fork など別のリモートの `main` への force push も拒否される。送り先を書かない明示の refspec (`git push -f origin feat`) にも `remote.<name>.push` の対応を当て、`main` に届くなら拒否する。force / delete / prune を伴う push の remote か refspec に `$`・バッククォートが含まれる場合は、展開後の値を判定できないので拒否する (#97)
- `sandbox-settings.json.template`: sandbox の外の `gh` で任意のコマンドを動かせる経路 (`gh config set browser` などの設定と `gh browse`・`--web` / `-w`) と、GitHub 以外のホストへ送れる `gh api --hostname`、`gh pr merge` を `permissions.deny` に足した。docker / kubectl / gcloud / Azure CLI / GnuPG / cargo / gem / Terraform の認証情報を読み取り拒否に足した。設定も入る `~/.yarnrc.yml`・`~/.m2/settings.xml`・`~/.gradle/gradle.properties` はビルドが壊れうるので README の候補にとどめた (#98)
- README: 既定ブランチを実際に守るのは GitHub の ruleset (削除の禁止・force push の禁止・PR 必須) で、hook と雛形はミスを防ぐ層だと明記し、導入手順に ruleset を有効にする手順を足した。push 権限のある token なら `gh api` で ref を直接書き換えられるため。`gh` の deny と hook が止められない形 (オプションの順序、`GH_HOST`・`GH_BROWSER` などの環境変数、`sh -c`・`nice`・`xargs` など未登録のラッパー) を書いた (#97, #98)
- `tests/hook-contract-test.sh` が、実在しない `HEAD` の向き先・`remote.<name>.push` の対応・`$` / バッククォートを含む送り先の拒否と、作業ブランチへの push を止めないことを検査する (#97)
- `tool-reminder.sh`: 送り先に `$`・バッククォート・ブレース展開 (`{main,feat}`・`{a..c}`) を含む push の拒否を、オプションの force / delete / prune に加えて、`+<refspec>`・`:<refspec>` で force / delete を指定する形にも当てた。`git push origin +$BRANCH` や `git push -f origin {main,feat}` が既定ブランチを巻き戻せたため。Claude Code が permission の照合の前に外すラッパー (`timeout`・`time`・`nice`・`nohup`・`stdbuf`) を既定で外し、`timeout` の時間と `nice -n` などの値を読み飛ばす。`timeout 30 git push -f origin main` を見逃していたため (#97)
- `sandbox-settings.json.template`: gh を sandbox の中に戻すまでの当面の対策として、`gh release` 全体・`gh run download`・`gh gist`・`gh api http...`・`gh * release`・`gh * browse` を deny に足した。sandbox の外の gh がローカルの任意のファイルに書き込めたり (`gh release download -O <path> --clobber`)、完全な URL で任意のホストに送れたりしたため (#98)
- README: ruleset の手順に「Required approvals」を 1 以上にすることと「Require approval of the most recent reviewable push」を足し、1人で開発するリポジトリでは自分の PR をマージできなくなる影響を書いた。「送り先と操作を限るのは token と ruleset」を「操作を限るのは token と ruleset。送り先のホストを限る手段はこの構成には無い」に直した。sandbox の外の gh が任意のファイルに書けること、gh を sandbox の中に戻す対応を別の issue で進めていること、HEAD を別の実在するブランチに付け替えると保護が外れること (既定ブランチが main / master 以外の場合)、`eval` とバッククォートの中のコマンドは hook が止めないことを書いた (#97, #98)
- `tests/hook-contract-test.sh` が、`+` / `:` の refspec とブレース展開を含む送り先の拒否と、ラッパーを外した判定を検査する (#97)

## 0.61.0 (2026-11-22)

- `design-review`: Agent 2 のデータフローの観点に並行性を足した。複数のプロセス・セッション・ジョブ・リクエストが同じ状態を同時に読み書きすることが設計書から読み取れる場合は、競合・二重実行・破損への対策 (排他、冪等、楽観ロック、原子的な書き込みなど) が書かれているかを見る。同時アクセスが読み取れない設計には推測で指摘しない。`design-doc` のデータフローの節にも、同時に読み書きされる状態があれば対策を書かせる (観点と節の1対1対応を保つため)。観点と節の数は変えていない。PR #1 のレビューで、`usage-log.sh` の read-modify-write に排他も原子的な書き込みも無いことを外部のレビューが指摘し、標準の観点では構造的に拾えなかったため (#3)
- `design-review`: Agent 6 (security-reviewer) を起動する条件に、機微情報 (個人情報・プロンプト・認証情報など) をファイル・ログ・キャッシュに保存する設計を足し、`security-reviewer` が抽出する信頼境界・その description・`--no-security` のときに実装後の `/security-review` を勧める条件にも同じものを足した。同じ PR で、プロンプト本文を既定の umask のまま書いていたこと (同じマシンの別ユーザーに読まれうる) も指摘されたが、これまでの条件 (外部入力・認証認可・秘密情報・外部公開エンドポイント) からは起動が決まらなかったため。セキュリティの観点は Agent 6 に集約する設計 (2026-07-18) なので、Agent 2 には足していない (#3)
- `tests/command-contract-test.sh` が、足した文言を検査する

## 0.60.0 (2026-11-22)

- `issue-implement` の §5 に「横展開のレビュー」を足した。差分が守りの処理を足す・直す・共通化する場合、`aidd:reviewer` に、同じ形の呼び出し元と兄弟の処理に同じ処理が当たっているかの観点だけを割り当てる。0.59.0 で 4-5 (実装者自身が同じ形の箇所に広げる) と `autonomous-review` の横展開観点を足したが、`autonomous-review` を使わない経路では実装者以外の目が入らなかったため。発動条件と割り当ては `autonomous-review` と同じにし、`autonomous-review` を使うときは重ねない
- `tests/command-contract-test.sh` が `test-perspectives` の文言 (0.59.0 で足した異常系・回帰・認可の観点) と、`issue-implement` の横展開のレビューを検査するようにした。0.59.0 では `test-perspectives` を検査しておらず、観点を消してもテストが落ちなかったため

## 0.59.0 (2026-11-22)

- `issue-implement` の実装手順に「同じ形の箇所に広げる」(4-5) と「テストや項目を消すとき」(4-6) を足し、4-4 に「前提を壊しても落ちないときに多い原因」を書いた。aidd で実装した2つのリポジトリ (約390コミット) のコードとテストを監査したところ、もっとも多かった根本原因が、守りの処理 (所有の確認、入力の検証、ログの形、例外の扱い) を1か所だけに足して、同じ形の兄弟の処理に広げていないことだったため。共通の関数に切り出しても、呼び出し元の一部にしか当てていない例があった。テストでは、テスト名が述べる前提 (ロールなど) を入力として渡していないもの、「〜しない」だけを確かめて対照の無いもの、テストの共通設定の mock が確かめたい性質を消しているもの、挙動を消したときにテストを消して代わりを書かなかったもの、既定の実行から外れた E2E が消した項目を確かめたまま残ったものが見つかった。完了報告には、広げなかった箇所 (deferred) と、消したテストと代わりを書く
- `test-perspectives`: 異常系に「失敗の後に起きるべきこと (ロックの解放、残りの続行、再実行での回復) と、コメントが主張する回復・再試行」を、回帰に「消す・改名する項目を参照する既存テスト (既定の実行から外れたものを含む)」を、セキュリティの認可に「同じ形の既存のエンドポイントにも同じ確認があるか」を足した。監査で、型だけを確かめて後始末を確かめない失敗の分岐のテストと、事実と違う「再実行で回復する」のコメントが見つかったため
- `autonomous-review`: 観点別レビューに横展開観点を足した。差分が守りの処理を足す・直す・共通化する場合、`aidd:reviewer` に、同じ形の呼び出し元と兄弟の処理に同じ処理が当たっているかを確かめさせる。この観点の結果を記録できるよう、`state.json` の `perspective_reviews` の `perspective` に `sibling_coverage` を足し、`schema_version` を `3` にした
- `tests/command-contract-test.sh` と `tests/autonomous-review-contract-test.sh` が、足した文言を検査する

## 0.58.0 (2026-11-22)

- `design-review`: Agent 2 のデータモデルの観点で、根拠の記載を求める範囲を `design-doc` に揃え、正規化を崩す・JSON 型・EAV・型の無い文字列カラムなどスキーマを緩める選択に絞った。それ以外の型の選択には根拠の記載を求めない。これまで観点の前半「型の選択と正規化に根拠があるか」に条件が無く、design-doc に従って書いた設計書でも、ふつうの型の選択に根拠が無いと指摘しえたため (#93)。`tests/command-contract-test.sh` は、絞った文言があることと、元の文言が戻っていないことを検査する
- `design-review`: Agent 1 の責務分割の観点で、コンポーネントごとのコード上の配置 (ディレクトリ・ファイル) が書かれているか、既存コードがあるなら既存の構造から外れる配置に理由が書かれているかを見るようにした。0.57.0 で `design-doc` の「構成と責務」に配置を書かせ、`issue-implement` で差分を配置と照らすようにしたが、design-review は配置の記載を見ておらず、design-doc の構成と design-review の観点の1対1対応から配置だけが漏れていたため。配置を書き忘れた設計書がレビューを通ると、issue-implement は差分の周りの既存の構造を配置とみなすが、新規のコンポーネントでは既存の構造が基準にならないことがある (#95)。README の索引に足し、`tests/command-contract-test.sh` は追加した文言を検査する

## 0.57.0 (2026-11-22)

- `design-doc` の「構成と責務」で、コンポーネントごとのコード上の配置 (ディレクトリ・ファイル) を書かせるようにした。既存コードがあれば既存の構造に合わせ、外れるなら理由を書く。`issue-implement` の完了条件に「配置」を足し、差分の各ファイルを設計書の配置と照らして、配置から外れたファイルと、設計が別のコンポーネントに割り当てた責務またはどのコンポーネントにも割り当てていない責務を引き受けたファイルを、置き直すか設計書を直して理由を書くまで完了にしない。責務の集中は行数の閾値ではなく設計の責務の割り当てで判定する。設計書が配置を持たない場合 (直行レーン、古い設計書) は差分の周りの既存の構造と各ファイルがすでに担う責務を配置と割り当てとみなし、外れるなら置き直すか理由を書く。完了報告に配置の照合結果を書く。AI が生成したコードが設計の構造に沿って置かれず、1か所に積み上がって肥大化するという利用者の懸念に対し、設計書は責務を書いても置き場所を書かず、実装側にも照合する手順が無かったため (#86)。spec 本文と実装の drift を後から検知する仕組みは #4 の対象で、ここでは扱わない。`tests/command-contract-test.sh` は `design-doc` の文言も検査するようにした

## 0.56.0 (2026-11-21)

- `design-doc` / `design-review`: 永続化を含む設計で、データモデルと設計で決まる範囲の性能を扱うようにした。design-doc はデータフローの節に、正規化を崩す・JSON 型・EAV・型の無い文字列カラムなどスキーマを緩める選択の理由と検討した代替案、主要な読み書きの経路の検索条件とインデックスの前提、一度に読む件数の上限を書かせる。design-review は Agent 2 のデータフローの観点で同じ点を見る。利用者から「テーブルの JSON 型は意図した設計なのか、AI 提案なのか」と問われ、型選択の根拠が設計書にもレビューにも無かったため。N+1 は実装で決まり設計書から読み取れず、推測の指摘になるので扱わない。節と観点の数は変えていない (#85)

## 0.55.0 (2026-11-21)

- `templates/sandbox-settings.json.template` を足し、README に「ローカルで権限を絞って使う」を書いた。aidd の skill をローカルで動かすと、エージェントは利用者の権限のまま Bash と `gh` を実行し、`gh auth login` の認証もそのまま渡るため、事故が怖いという声があったため (#84)。雛形は Bash を sandbox に入れ (`failIfUnavailable`・`allowUnsandboxedCommands: false`)、確認なしの通信先を GitHub と npm・PyPI に限り、`~/.ssh`・`~/.aws`・`~/.config/gh`・`~/.netrc`・git の credential store の読み取りを sandbox 内の Bash と `Read` ツールの両方で拒否し、`Write` / `Edit` の作業ディレクトリ外への書き込みを拒否し、skill が使わない `gh extension`・`gh alias`・`gh pr checkout`・`gh repo clone` を拒否する。`gh` は macOS の sandbox で TLS の検証に失敗しうるので sandbox の外に出し、代わりに対象リポジトリだけの fine-grained PAT を `GH_TOKEN` で渡す手順を案内した。HTTPS の `git push` は、継承した helper を github.com についてリセットし、`GH_TOKEN` を返す credential helper をリポジトリの git 設定に置く手順を案内した (sandbox 内では `osxkeychain` と `gh auth git-credential` が使えないため)。この helper が sandbox 内の `GH_TOKEN` を使うので、`GH_TOKEN` を `credentials.envVars` で隠すことはしない。`gh` が sandbox の外に出ない場合 (コマンド置換・書き換え hook・admin-required) と、npm・pip のキャッシュと pip の TLS の扱いも書いた。完全な隔離が要るときは aidd-autopilot を案内する。`settings.json.template` に混ぜなかったのは、`failIfUnavailable` が sandbox の使えない環境で起動を止めるため。`/aidd:doctor` での検出と、`rm -rf`・force push などの破壊的な操作をどこで止めるかは今回の対象外

## 0.54.0 (2026-11-21)

- `issue-implement` の完了報告と `autonomous-review` の `report.md` に、観点とテストの対応表 (観点 (優先度) / テスト (ファイル:テスト名) / 前提を壊して落ちたか / 未実装の理由) を書かせるようにした。must の観点は全件、should / could はテストを書いたものだけ、既存テストでカバー済みならそのテスト名を書く。これまで観点は `docs/test-perspectives/` に残っても、どの must がどのテストで守られているか、書かなかった観点とその理由、前提を壊して落ちたかの確認結果が報告に残らず、人は観点ファイルとテストコードを突き合わせるしかなかったため (#87)。`tests/command-contract-test.sh` は `issue-implement` の文言も検査するようにした

## 0.53.3 (2026-11-18)

- `/aidd:eval` に `crosscut` ケースを足した。385行の設計書で、コアシードの多くは複数の節を照らし合わせないと見つからない。既存の3ケースは短く、design-review と素の Opus 5.5 がどちらも満点を取り、差が測れなかったため (#75)。シードはケース作成時に意図して埋め、design-review の出力からは作っていない。プロンプトは変えていない (#76)

## 0.53.2 (2026-11-18)

- `issue-implement`: 設計レーンで規模超過になったときに提案する `/aidd:issue-split` に、設計書のパスとこの issue の番号を渡すようにした。issue-split は親を推測で結び付けないので、番号が無いと子がこの issue のサブ issue に登録されず、`issue-select` も親を「open の子を持つ親」として候補から外せなかったため

## 0.53.1 (2026-11-17)

- `skill-gate.sh`: Cursor の Read の拒否を、パスの文字列ではなくファイルの同一性 (`os.path.samefile`) で判定するようにした。macOS の既定のファイルシステムは大文字小文字を区別しないため、`skills/Autonomous-Review/skill.md` のような綴りで同じ SKILL.md を読むと拒否が外れていた。python が判定できないときの fail-closed は、Read なら `deny` を返す (Cursor は `ask` を無視するため、`ask` では素通りになっていた)。件数の記録はロックを待たない (判定を出したあとにロック待ちで hook がタイムアウトすると、hook の失敗として扱われうるため)。いずれも PR #80 のマージ後に回した `/aidd:autonomous-review` の指摘

## 0.53.0 (2026-11-17)

- `autonomous-review` をモデルからも起動できるようにした。`gh pr create` 前の警告と `issue-implement` がこの skill を案内しているのに、`disable-model-invocation: true` のためモデルは従えず、ユーザーが手で打つまでフローが止まっていたため。代わりに `hooks/scripts/skill-gate.sh` を足し、モデルが Skill ツールで起動する前に必ず `ask` でユーザーの許可を取る。許可は SKILL.md の文面ではなく hook で強制する。対話の default / auto / bypassPermissions、allow ルール、サブエージェントのどれでも確認が届き、headless (`-p`、bypass を含む) では拒否として働くことを実測した。ユーザーが手で打った起動には確認は出ない。名前は接頭辞・先頭の `/`・大文字小文字をならして照合する (接頭辞なしの名前が hook に届くことを実測したため)。判定を出してから件数を `~/.claude/aidd/skill-gate.json` に記録し、記録の失敗で判定を落とさない (起動に失敗した hook は Claude Code が素通りさせることを実測したため)
- Cursor はこのフラグを解釈し、`preToolUse` の `ask` は無視するが `deny` は効くことを実測した。そこで Cursor ではモデルによる `skills/autonomous-review/SKILL.md` の `Read` を拒否し、`/autonomous-review` を手で打つよう案内する。`harness-adapter.sh` は、Cursor のすべての Read が通るため、`autonomous-review` を含まない入力では python を起動せずに終わる。Codex は `openai.yaml` で暗黙起動を止めたまま
- `tool-reminder.sh`: レビュー証跡の警告に「ユーザーが実行を断った場合は、このブランチでは再び起動せず、PR 本文に未実施と書く」を足した。断っても証跡は残らず、警告 → 起動 → 確認が `gh pr create` のたびに繰り返されるため
- Codex: `hooks.json` の `^Skill$` エントリが変わったので、`/hooks` で信頼し直すこと
- hook が無効な環境 (`disableAllHooks` など) と hook が起動できない場合は、確認なしで起動しうる。設計と実測は `docs/superpowers/specs/2026-11-14-autonomous-review-auto-invocation-design.md`

## 0.52.0 (2026-11-07)

- `/aidd:eval` の手順4で、キー外の指摘を人が1件ずつ分類するのをやめ、判定エージェント2体に分類させるようにした。人が確認するのは、判定が割れたものと誤検出だけになる。素の Opus 5.5 との比較 eval (#75) でベースラインが1回あたり29〜34件の指摘を出し、1件ずつの分類は回らなかったため。誤検出の判定には本文の行の引用を必須にした。あわせて、総トークン・最終報告の指摘件数・ノイズ率を指標に加えた。比較で design-review 側のコストとノイズを記録しておらず、比べられなかったため。design-review・refuter・arbiter のプロンプトは変えていない (#74)

## 0.51.0 (2026-11-06)

- `/aidd:eval` に偽指摘を混ぜ、refuter が誤った指摘を落とせるかを測るようにした。これまで refuter に渡るのは実在する欠陥だけで、本物を棄却しない側しか測れていなかった。敵対的レビューを残すか削るかをデータで決めるため。偽指摘は `tests/eval/planted/`、反証の根拠はキーに置く。design-review・refuter・arbiter のプロンプトは変えていない

## 0.50.1 (2026-10-28)

- `tool-reminder.sh` と `usage-log.sh` を `python3 -I -c` で起動する。`python3 -c` は sys.path の先頭に cwd を入れるので、利用側に `json.py` があると標準ライブラリの代わりにそれが実行されていた。判定ロジックは変えていない。`write-guard.sh` は #34 で同じ対処済み (#43)

## 0.50.0 (2026-10-28)

- `adr` / `design-doc` / `design-sync` / `doctor` / `infra-audit` / `issue-implement` / `test-perspectives` を `skills/<name>/SKILL.md` に移し、空になった `commands/` を消した。Codex はプラグインに commands を同梱せず、Cursor は skills を勧めるため。Claude Code の `/aidd:<name>` は skill の `name:` で残る。`doctor` の項目1–2は Claude Code 以外ではスキップして「Claude Code のみ」と書く。未確認の Codex / Cursor 導入パスは書いていない。それ以外の手順は変えていない (#61)

## 0.49.0 (2026-10-28)

- `issue-split` / `issue-select` / `retro` / `asset-audit` / `incident-retro` を `skills/<name>/SKILL.md` に移し、`commands/` から消した。Codex はプラグインに commands を同梱せず、Cursor は skills を勧めるため。Claude Code の `/aidd:<name>` は skill の `name:` で残る。`incident-retro` の memory 候補に Codex の `AGENTS.md` と Cursor の rules を足した以外、手順は変えていない (#60)

## 0.48.0 (2026-10-28)

- `autonomous-review` を `skills/autonomous-review/SKILL.md` に移し、`commands/` から消した。Codex はプラグインに commands を同梱せず、Cursor は skills を勧めるため。Claude Code の `/aidd:autonomous-review` は skill の `name:` で残る。レビュー手順・品質ゲート・state.json スキーマは変えていない (#59)

## 0.47.0 (2026-10-28)

- `design-review` と `eval` を `skills/<name>/SKILL.md` に移し、`commands/` から消した。Codex はプラグインに commands を同梱せず、Cursor は skills を勧めるため。Claude Code の `/aidd:design-review` / `/aidd:eval` は skill の `name:` で残る。パイプライン本文は変えていない（配置と `$ARGUMENTS` / AskUserQuestion の前文だけ） (#58)

## 0.46.0 (2026-10-28)

- `.codex-plugin` と `.cursor-plugin` に `"skills": "./skills/"` を載せた。hooks だけの宣言だと、既存の自動 skill（`adr-recall` など）が Codex / Cursor に届かなかった。`.claude-plugin` には `skills` キーを付けない（規約で `skills/` を見つける。reqd / stdd / uidd と同じ）。タスクコマンドはまだ `commands/` にあり Claude Code のみ。後続で skills へ移すときの置き場・`AskUserQuestion` の解釈・`commands/` を残さない方針は `.claude/CLAUDE.md` に書いた (#57)

## 0.45.0 (2026-10-28)

- Codex 用の custom agent TOML を `.codex/agents/` に置いた。正本は既存の `agents/*.md` で、`scripts/generate-codex-agents.py` が必須3キー (`name` / `description` / `developer_instructions`) だけを出す。spawn 名は `aidd-reviewer` のように接頭辞を付け、公式サンプルの `reviewer` とぶつからない。Codex のプラグイン導入では TOML は届かないので、`scripts/install-codex-agents.sh` が `~/.codex/agents/`（`--project` なら今のリポ）へコピーする。`/aidd:doctor` がその未導入と版ずれを見る

## 0.44.0 (2026-10-27)

- Cursor の Write にも `write-guard.sh` を配線した（手順0で実測した `preToolUse` の `file_path`）。Edit はまだ対象外。adapter は deny と `additionalContext` を同時に残し、Cursor では nudge を `agent_message` に載せる。`user_email` に加え `generation_id` / `cursor_version` / `workspace_roots` も子スクリプトへ渡さない。python3 が無いときは sentinel ファイルではなく `adapter-skips.json` に `no_python3` を書く

## 0.43.0 (2026-10-27)

- Codex と Cursor でも git/gh の deny と、Codex の新規ファイル deny を効かせる adapter を足した。判定スクリプト (`tool-reminder.sh` / `write-guard.sh`) は書き換えず、入力を Claude Code の形に揃えて呼び、返事を戻す。`hooks.json` の既存7エントリは変えず、末尾に `apply_patch` → `harness-adapter.sh write-guard.sh` を1つ足した (Codex の信頼はエントリ位置を見るため)。Cursor 用は `hooks/hooks-cursor.json` (Shell と SessionStart のみ。Write は対象外)。導入は `.codex-plugin` / `.cursor-plugin` の hooks 宣言。失敗は exit 0 で素通りし、`adapter-skips.json` に件数だけ残す。`/aidd:doctor` がその理由と、記録された `cursor_version` が fixture の版と違うことを出す。Codex では `/hooks` での信頼が必要で、hooks.json のエントリが変わるリリースでは信頼し直す

## 0.42.0 (2026-10-03)

- `issue-split.md`: 文面に無く、実行のたびに判断が揺れていた5点を決めた (#48)。(1) 重複は検索に当たった issue のタイトルと、決まらなければ本文から同じ作業かで判断し、判断がつかないものは作らず「重複の可能性」として候補の番号を報告する (迷って作ると同じ作業の issue が二つになるため)。(2) 失敗した操作は再試行しない (作成は応答だけ失敗して実際には作られていることがあり、再試行すると二重に作るため)。(3) 依存先が作られなかった後続の単位も作り、本文の依存欄に単位名を書いて「未登録の依存」として報告する。(4) 未登録の依存は読み直しの照合に含めず、最後の一覧の「未登録の依存」にだけ書く (`gh` を差し替えた検証で、登録に失敗した組を読み直しの結果でも「食い違い」と書く実行と書かない実行があったため)。(5) 実行環境がコマンドを拒否したら、残りの GitHub への書き込みをすべて止め、読み直しと最後の一覧は行う (拒否は同じ種類の操作に続けて当たり、迂回してはならないため)。止めるのは書き込みだけで、拒否・失敗した読み取りは結果が無いものとして扱う (検索の失敗・重複の可能性・未確認。拒否されたコマンドは終了コードも無いため)。親の登録に失敗した issue も、未登録の依存と同じく読み直しの照合から除き、親の欄にだけ書く。登録の前の `id` の取得は、その登録の一部として扱う

## 0.41.2 (2026-10-03)

- `issue-split.md`: 重複検索に `--json number,title,state` と `--jq` を付け、1行目に件数を出して、その値で上限を判定する。1行目が件数の形でない結果も「検索の失敗」に含め、作成しない (未作成の単位・未登録の依存・最後の一覧の区分にそのまま入るため)。検索結果の区分は上から順に当てはめ、重複が見つかれば件数が上限でも重複とする (重複と上限が同時に当たるときの分類が決まっていなかったため)。`--json` の無い一覧は、出力を縮める CLI ラッパー (RTK など) を通すと「残り N 件」のように省略され、行数を数えても件数にならないため。`gh` を差し替えて上限の100件を返させた検証で、モデルが省略表示から 20 + 80 = 100 と推し量って判定していた。利用者が `--json` を付けたコマンドはラッパーが書き換えずに通すことを確かめた

## 0.41.1 (2026-10-03)

- `issue-select.md`・`issue-split.md`: `gh api` が失敗したときの扱いの理由を事実に合わせた。0.41.0 では「空の結果と区別できない」と書いたが、実際には失敗すると `--jq` が当たらず、エラーの JSON (`"status": "401"` など) が標準出力に出る (401・404 で確認)。手順 (終了コードで判定し、失敗は「依存を確認できない」「未確認」とする) は変えない。理由が違うと、出力が空かどうかで判定する読み方を許し、エラー JSON の数字を issue 番号と読み違えるため
- `issue-split.md`: 作成しなかった単位と登録できなかった依存の扱いをまとめて決めた。重複検索には `--limit 100` を付け (`gh issue list` は既定で30件しか返さず、取りこぼしても終了コードは0のため)、結果ごとに「重複 / 検索の失敗 / 検索の上限 / 作成」のどれかに決める。検索の失敗と上限は重複なしとみなさず作成しない (同じ issue を二重に作るため)。上限に届いてもキーワードを絞って続けない (広いキーワードでだけ当たる重複が見えなくなるため)。検索の失敗・検索の上限・作成の失敗で issue の無い単位を「未作成の単位」とし、登録に失敗した依存と未作成の単位を片側に含む依存を「未登録の依存」として報告する。読み直しの照合は未登録の依存を除いて行う。最後の一覧には、読み直した issue (作成した issue と依存の後続側になった既存の issue。親の登録の失敗と読み直しの結果を含む)・作成しなかった単位と理由・未登録の依存の3つを載せる。親と blocked by は読み直した値を書き、未確認を分割案の値で埋めない。それまでは失敗の扱いを経路ごとに足していたため、作成の失敗や絞った再検索のように、どの規則にも当たらない経路が残っていた

## 0.41.0 (2026-10-02)

- `issue-split.md`: 元の issue が引数 (番号・URL) か設計書で明示されている場合、新しく作成した issue をそのサブ issue に登録する。本文に設計書のパスしか残らず、分割した issue から元の要求をたどれず、親で進み具合も見えなかったため。親は推測で決めない (無関係な issue に子が付くため)。`gh` にサブ issue のフラグが無いので REST API (`POST .../issues/<親>/sub_issues`) を使い、`sub_issue_id` には番号ではなく `id` を整数 (`-F`) で渡す。重複として報告した既存の issue は別の親を持つことがあるので登録しない。登録の失敗は番号と理由を報告する
- `issue-select.md`: open のサブ issue を持つ親 issue を候補から外し、open の子の番号を添えて報告する (子は他の候補と同じ判定にかける)。上の変更で親は子がすべて閉じるまで open のまま残り、作業の無い親を「着手できる issue」として提案するため
- `issue-split.md`: 分割案の「依存」を GitHub の blocked by (`POST .../issues/<後続>/dependencies/blocked_by`、`issue_id` は `id` を整数で) として登録する。依存が本文の文章にしか無く、先行する issue が閉じる前に後続へ着手できてしまうため。分割案に無い依存は足さない (承認されていない判断になるため)。循環する分割案は issue 化の前に作り直す。依存の片側が重複として報告した既存の issue なら、先行側でも後続側でもその既存の issue を使う (blocked by の追加は既存の関係を置き換えないため)。登録後は応答ではなく、サブ issue と blocked by の一覧を読み直して分割案と照合し、食い違いを報告する。読み直しが失敗したら、空の結果と区別できないので一致とみなさず「未確認」とする
- `issue-select.md`: open の issue に blocked by されている issue を候補から外し、先行する issue を報告する。上の変更で登録した依存を、着手の判断に使うため。どちらの判定も件数ではなく番号を出して確かめる (`--paginate` では `--jq` が1ページごとに評価され、件数が行に分かれるため)。確認のコマンドが失敗した issue は、該当なしと区別できないので「依存を確認できない」として外す

## 0.40.0 (2026-09-30)

- `write-guard.sh`: 資産重複の案内に、`AIDD_ASSET_OVERLAP_PLUGINS` (コロン区切りのディレクトリ) で指定した他のプラグイン (superpowers など) の資産を加える。一覧が aidd だけだと、利用側で superpowers の skill と役割の重なる資産を作っても知らせられなかったため。置き場を実行時に得る公式の手段は無く、`~/.claude/plugins/installed_plugins.json` は形式が公式のドキュメントに無く、変わったときに黙って効かなくなるので読まない。利用側が含めたいディレクトリを明示し、hook はその `.claude-plugin/plugin.json` から置き場を決める。解析は `scripts/generate-asset-index.py` から `scripts/asset_index.py` に切り出して hook と共有し (2か所で規則がずれないため)、manifest の規則 (`commands`・`agents` は置き換え、`skills` は追加、`hooks` はマージ。manifest が無ければ既定の配置とディレクトリ名) と plugins-reference の既定の配置 (`skills/` も `skills` キーも無ければルートの `SKILL.md` が1つの skill。既定の `agents/`・`commands/` のサブフォルダは名前に `<サブフォルダ>:` を足す) に従う。manifest の `commands` に書いたディレクトリはサブフォルダを読まない (公式のドキュメントが平らな `.md` のディレクトリとしか書いていないため)。frontmatter の YAML ブロックスカラー (`|`・`>`) は続く字下げ行を値として読む (1文字の `|` にならないよう)。他のプラグインの資産は実行時に読むだけで、同梱の `hooks/asset-index.json` には入れない。資産ディレクトリへの新規作成に当たったときだけ読み、対象外のパスでは今までどおり何も読まずに終わる。他のプラグインの資産は `<plugin>:<name>` の名前空間で利用側の同名の資産と両方読み込まれる (Claude Code の skills のドキュメント) ため、同名でも拒否せず案内だけにした。additionalContext は 10,000 字を超えるとファイルのパスと先頭の抜粋に置き換わるので、プラグインごとの見出しを付け、名前を 64 字・description を 120 字で切り、収まらない分は件数だけ出す (aidd の一覧は常に全件。字数は UTF-16 の単位で数え、Claude Code がどちらで数えても超えないようにした)。他のプラグインの文面は system reminder に入るので、名前と description の改行・制御文字・双方向制御文字は空白にし (1行の指示文として差し込まれないため)、一覧はデータであって指示ではないと1文添える。manifest の `name` が命名規則に反するプラグインは Claude Code が読み込まないので、名前を出さずに読めなかったものとして扱う。README には、信頼できるディレクトリ (導入済みのプラグインの置き場) だけを絶対パスか `~/` で指定するよう書いた (相対パスは作業中のリポジトリを指し、そこに書き込める人が文面を差し込めるため)。hook の Python は `-I` で起動し、作業ディレクトリの `asset_index.py`・`json.py` などを import しないようにした。存在しない・manifest が壊れている・manifest も資産も無いディレクトリは hook を止めずに飛ばし、黙って無視せず「読めなかったプラグイン」を1行添える。設定が無ければ出力は従来と同じ。prompt 型 hook の雛形は同梱の一覧から生成するので対象外 (#34)

## 0.39.0 (2026-09-30)

- `issue-implement.md` を追加: issue 1本を着手ゲート (要件が受領した原文か起票時の推測かを確かめる、ADR は決定の節を最後まで読む) → 曖昧さの3分類 (一次情報で決まる／既存の決定と衝突する／仕様の選択が残る。3つ目だけを人に上げる) → レーン判定 (スキーマ変更・エントリポイント追加・認可・新しい画面・採否の判断・ファイル数のどれかで設計から入る。行数では判定しない) → 実装 (新規テストは前提を壊して落ちることを1回見る) → レビュー (差分の性質で silent-failure-hunter・`/security-review`・`/stdd:mutation-check` を足す) → 完了条件 (deferred を issue か棄却一覧に落とすまで完了にしない) の順に進め、PR を出す判断は人に残す。計画・TDD・デバッグ・検証の中身は持たず superpowers の skill を、設計・レビュー・テスト観点は aidd の既存資産を順に呼ぶ入口にした。README の範囲 (実装フェーズは superpowers に委ねる) を保ったまま、どの順でどの条件で呼ぶかという aidd 固有の判断を毎回の手書きプロンプトから外すため (#24)
- `issue-select.md` を追加: open issue から今着手できる分を選ぶ。進行中の作業 (未 push の実装済みブランチを含む) を先に見て、本文の冒頭と決定済みの ADR を確かめ、人の手続きが要るものと衝突する組み合わせ (同じ画面・共有部品・同じモデル・同じテストファイルの新規作成・マイグレーションの同時進行・ADR の採番) を外し、提案で止める。ラベルは絞り込みと、付いている優先度ラベル (系列の規約か `.aidd/issue-priority.md` の定義) での並べ替えにだけ使い、優先度の基準を持たない (判定と付与は `aidd:issue-priority` skill の役割。ラベルが無ければ番号順)。未 push のブランチはリモートにも PR にも現れず、見落とすと同じ issue を二重に実装するため (#24)
- README: 上記2コマンドを索引に追加し、冒頭の superpowers との範囲の記述と pr-review-toolkit の連携点を更新 (#24)

## 0.38.0 (2026-09-30)

- `skills/parallel-coordinator/`: 複数の issue・タスクを worker に並行実装させるコーディネーターの規律を追加。並列化の一般的な進め方は `superpowers:dispatching-parallel-agents` / `subagent-driven-development` / `using-git-worktrees` を指すだけにし、それらに無い差分だけを置く: 組み込みサブエージェント (`isolation: "worktree"`、バックグラウンド実行、完了通知、`SendMessage`) を既定とする実行環境、worktree が既定ブランチから切られること、`subagent-driven-development` の並列禁止が worktree で分けた worker には当たらないこと、`model` 省略時の決まり方と fork (`aidd:model-selection` 参照)、検証環境の割り当て、worktree 内の hook・スクリプトは `CLAUDE_PROJECT_DIR` ではなく入力の `cwd` を使うこと、外部実行環境の手順を写さないこと、spec に書く事実の確かめ方、共有ファイルの衝突、マージ順と rebase、worker への指示、報告の検証。複数 issue の並行実装で、古い issue 本文から書いた spec、新しく作るテストファイルの衝突、新しいテストが1度も CI で走らないまま後発がマージされること、数え直されない worker の報告が繰り返し起きたため (#25)

## 0.37.0 (2026-09-30)

- `asset-audit.md` (新規): 利用側プロジェクトの `.claude/` と `CLAUDE.md` を棚卸しし、削除・改訂・修正・統合・見直しの候補を根拠つきで出す。基準は、一定期間発火しない hook、期間内 (直したならその後) に `error` 行・`killed` 行・終わりの行が続かない `start` 行を持つ hook (削除ではなく修正候補。直す前の古い失敗で修正候補に残り続けないため期間で区切る)、参照先が消えた・状態を述べる記述が食い違う、前提が変わった、上流に吸収された、2箇所に同じ基準がある、観測1件からの一般化。候補が0件なら「問題なし」で終えず、基準と根拠の不足を疑う。実施日の記録 (サンドボックスでは `~/.claude/aidd/` に書けないことがある) に失敗したら黙って続けず、ユーザーが実行するコマンドを示す (nudge が止まらなくなるため)。規約と hook は事故のたびに足されて単調に増えるのに、削る入口が無かったため。`/aidd:retro` と同じ型だが、retro は aidd 自身の資産、こちらは利用側の資産と境界を分けた
- `incident-retro.md` (新規): セッションの事故を棚卸しし、再発防止の置き場をコード (今直さないなら issue) → hook → ADR (決定とその理由) → `CLAUDE.md` / memory (リポジトリを移っても効くか) → コマンドの順で決める。ADR を規則より前に置くのは、設計判断も「判断を伴う規則」に当てはまり、後ろに置くと ADR に届かないため。一般則にする前にその規則で壊れるものを1件挙げさせ、足す前に既存の記述との重複を確かめる。置き場を決めずに書くと同じことが2箇所に書かれるため。ADR・issue は `/aidd:adr`・`/aidd:issue-split` に委ね、中身を複製しない
- 両コマンドは `disable-model-invocation: true` にした。正典から記述を削る・足す判断を、モデルが自分の判断の続きとして始めないため (プラグインの commands も skills と同じ frontmatter を受けることを Claude Code のドキュメントで確認)
- `templates/aidd-hook-log.sh` (新規): 利用側の `.claude/settings.json` に書いた hook を包み、発火ごとに時刻・イベント名・`ok` / `block` / `error`・終了コードを `~/.claude/aidd/projects/<キー>/hook-log/` に記録するラッパー。包んだ hook の stdin・stdout・stderr・終了コードはそのまま通し、振る舞いを変えない。timeout などでラッパーが TERM / HUP / INT を受けたら包んだ hook も止め、`killed` 行を書いて同じシグナルで終わる (包んだ hook が孤児として走り続けず、常に止まる hook が「発火しない」に見えないため)。SIGKILL に備え、実行前にも `start` 行を書く。記録開始の目印は hook ごとの `<hook-id>.since` にした (後から包んだ hook が「発火しない」に見えないため)。記録のキーは git の共通ディレクトリの親から作り、worktree を含めて1リポジトリ1キーにした (hook の `CLAUDE_PROJECT_DIR` はセッション開始時のルートのまま、`/aidd:asset-audit` を実行するシェルの cwd は worktree や `cd` 先に移り、キーが食い違うため)。hook の入出力の中身は記録せず、外部送信もしない。「発火しない hook」を判定する記録がどこにも無かったため。無効化は `AIDD_DISABLE_HOOK_LOG=1`。CI の shellcheck の対象に `templates/*.sh` を加えた
- `session-start.sh`: `/aidd:asset-audit` の最終実施日 (未実施ならラッパーが最初の hook の記録を始めた日) から `AIDD_AUDIT_INTERVAL_DAYS` (既定30日。10進で読み、1〜5桁の数字以外は既定値) が過ぎたプロジェクトでだけ、棚卸しを促す1文を出す。どちらの記録も無いプロジェクトでは出さない (常時注入を増やさないため)。無効化は `AIDD_DISABLE_AUDIT_NUDGE=1`。`retro.md` にも対象の境界を1行追記した (#26)

## 0.36.0 (2026-09-30)

- `write-guard.sh`: 利用側で `.claude/{hooks,skills,commands,rules,agents}/` (プロジェクト側と `~/.claude/` 側) に新しい資産を作ろうとしたら、aidd の資産一覧 (名前と description) を additionalContext で渡し、役割が重なるならそれを使うか aidd への要望として起票するよう促す。運用ルール4 (重複禁止) は aidd を作る側の規則で利用側には効いておらず、利用側で似た資産を作ると同じ規則が2か所で別々に直され片方だけ古くなるため。定期的な棚卸しで見つけるより、作る瞬間に知らせる方が消す手間が残らない。重なりの判断はモデルに任せ、aidd の command・skill・agent と同名のときだけ拒否する (command と skill は同じスラッシュ名前空間なので互いに比べる。command・agent は種類のディレクトリ直下のファイルだけ比べ、サブディレクトリ内は一覧の案内だけにする。`commands/adr/new.md` は `/adr:new` で `aidd:adr` と衝突せず、agent の名前はファイル名でなく frontmatter の `name` で決まるため)。既存の資産と既存 skill 内のファイルは対象外。`AIDD_DISABLE_ASSET_OVERLAP=1`・`AIDD_ASSET_OVERLAP_DIRS`・`AIDD_ASSET_OVERLAP_DENY_SAME_NAME=0` で調整できる。hooks.json の `if` では絞らない (1ハンドラ1ルールで、作業ディレクトリ配下にしか当たらず `~/.claude/` を拾えないため、スクリプト内で判定する) (#28)
- `hooks/asset-index.json` と `scripts/generate-asset-index.py` を追加。実行時に資産一覧を返す公式の手段が無いため、リリース時に一覧を生成して同梱し、hook は `${CLAUDE_PLUGIN_ROOT}` から読む。skill・command・agent の置き場は manifest で差し替えられるので、生成スクリプトは `plugin.json` の `commands`・`agents` (既定の走査を置き換える)・`skills` (既定に追加する)・`hooks` を読んで置き場を決め、ディレクトリを決め打ちで走査しない。一覧と実物のずれは CI (`validate.yml`) に足した `python3 scripts/generate-asset-index.py --check` と `tests/hook-contract-test.sh` で検出する (CI は `tests/*.sh` を実行しないため、資産を足す PR が一覧の再生成を忘れても通ってしまうのを防ぐ) (#28)
- `asset-overlap-prompt-hook.json.template` を追加。厳格に止めたい利用側向けに、Write のたびにモデルが aidd の資産一覧と意味の近さを判定して拒否する prompt 型 hook の雛形 (既定では無効)。Edit はファイルを作れないので Write だけを対象にし、資産ディレクトリごとに `if: Edit(**/.claude/<dir>/**)` で絞る (Edit 形式のルールは Write にも当たる)。prompt 型 hook はファイルの有無を見られないため、既存資産の上書きも判定される点を templates/README.md に書いた (#28)

## 0.35.0 (2026-09-30)

- `write-guard.sh` を追加。Write・Edit・NotebookEdit の PreToolUse を1本の dispatcher で受け、まだ存在しないファイルがサンドボックスの読み取り拒否によく入る名前 (`.env*`・`*.pem`・`*.key`・`*secret*`・`*credential*`・`*token*.json`・`*/.ssh/*` など) に当たるときだけ拒否する。そうした名前で作ったファイルは sandbox 内の git・テスト・シェルから読めなくなり、作った後で気づいて名前を変える手戻りが複数セッションで起きていたため。Claude Code には読み取り拒否の既定リストが無い (`sandbox.filesystem.denyRead` の既定は未設定) ので、既定パターンは aidd が持ち、`AIDD_UNREADABLE_NAME_PATTERNS` で利用側の設定に合わせて差し替え (書き方は `sandbox.filesystem.denyRead` と同じで、`~/`・`/`・`//`・cwd 相対を解決し、ディレクトリはその下すべてに当たる。`Read(...)` の deny ルールは `/` の意味が違うため README の書き換え例に従う)、`AIDD_DISABLE_UNREADABLE_NAME_GUARD=1` で止められる。hooks.json では `if` で絞らない (名前はどの場所にも現れ、1つの permission ルールでは表せない)。既存ファイルと対象外のパスでは何も出さずに終わる (#21)

## 0.34.0 (2026-09-30)

- `four-kinds-check` skill を追加。`CLAUDE.md.template` の4分類 (コードには How、テストコードには What、コミットログには Why、コードコメントには Why not) を、staged diff の追加行のコメント・テスト名と、これから書くコミット本文に当てて確かめる。テンプレートは規約を持つが、守られているかを見る手段が無かったため。0.29.0 では「ほぼ全タスクで発火する」として skill 化を見送った。発火の条件にした「追加行にコメントかテスト名がある、またはコミット本文を書くとき」はほぼ毎回のコミットに当たるため、実際に絞っているのは、規約を採るプロジェクト (`CLAUDE.md` に「コメントの置き場所」の節がある、または `AIDD_COMMIT_WHY_CANON` を設定した) に限ったことである
- `tool-reminder.sh`: `git commit` の後に HEAD を検査し、足りなければ注入する。本文 (最後の段落にある除外するトレーラーを除く) の有無は、`AIDD_COMMIT_WHY_CANON` を設定したか、リポジトリの `CLAUDE.md` に「コメントの置き場所」の節があるときだけ見る。件名の Conventional Commits 形式は、`AIDD_COMMIT_TYPES` を設定したか、commitlint の設定があるときだけ見る (`Revert "..."` は除く)。規約の違うリポジトリ (日本語の件名など) で `git commit --amend` を促さないため。PreToolUse でコマンド文字列からメッセージを切り出すと `-m "$(cat <<'EOF' ...)"` で偽陽性になるため、確定後の HEAD を読む。判定済みの SHA は `~/.claude/aidd/commit-why.json` に置き、同じコミットでは1回だけ鳴らす (`--amend` は新しい SHA なので改めて見る)。`git commit ... && git push` の push が拒否されたときのように、コミットの後のコマンドが失敗すると PostToolUse ではなく PostToolUseFailure が届くため、PostToolUseFailure にも登録し、そこではコミットの検査だけを行う。コミット自体が失敗した場合は HEAD が古いまま (他人のものかもしれない) なので、10分より前のコミットは見ない。マージコミットと `fixup!` / `squash!` / `amend!` も見ない。受理する type・本文を免除する type・除外するトレーラー・正典は `AIDD_COMMIT_TYPES` / `AIDD_COMMIT_BODY_EXEMPT_TYPES` / `AIDD_COMMIT_IGNORED_TRAILERS` / `AIDD_COMMIT_WHY_CANON` で設定する (#20)

## 0.33.0 (2026-09-30)

- `issue-priority` skill を追加。issue を読んで優先度ラベルを判定・付与する。深刻さと広さの2軸で出発点を決め、放置コストで1段上げる (「重要だから上げる」ではなく「待たせられないから上げる」)。最上位は自分だけで付けず根拠を示して確認し、既存のラベルは黙って張り替えず、系列が独自のラベル運用を宣言していれば上書きしない。既定のラベルは `priority:P0`〜`P3` の4段で、ラベル名・段数・追加の軸は利用側の `.aidd/issue-priority.md` で定義できる。issue の選定コマンド (#24) はラベルを消費するだけで基準を持たないため、基準を別の skill に置いた。各軸の上位は4段のうち先頭の2段とし、段の順序は `P0` を最上位とする (ラベルで並べる側が順序を決められるように)。優先度の付与や見直しを頼まれていない起票では、`AIDD_REQUIRED_LABEL_PREFIX`・`.aidd/issue-priority.md`・`gh label list` の優先度ラベルがどれも無ければ何もしない。ラベルの作成は明示的に頼まれたときだけ提案する (優先度ラベルを使わないリポジトリで、起票のたびに判定と確認を挟まないため)
- `tool-reminder.sh`: `AIDD_REQUIRED_LABEL_PREFIX` を設定すると、その接頭辞のラベルが無い `gh issue create` を拒否する。文書で「必ず付ける」と書いた規則は、書いた本人の起票でも守られなかったため hook で揃える。そのラベルを持たないリポジトリで起票できなくならないよう、未設定なら判定しない。`gh -R <repo> issue create` のようにグループの前に `-R` / `--repo` を置いた形も判定する (#27)

## 0.32.0 (2026-09-30)

- `tool-reminder.sh`: 複数のセッションが同じリポジトリを扱うと起きる事故を止める3つの判定を足した。手順書では止まらなかったため。(1) 未コミットの作業を失う git 操作 (`stash` の `list` / `show` 以外、`reset --hard`、パスを指定した `checkout` (`checkout -- <path>`、`checkout .`、`checkout <tree-ish> <path>`、コミットでなく作業ツリーに実在する名前だけの `checkout <path>`)、`checkout -f` / `--force`、`switch -f` / `--force` / `--discard-changes`、`--staged` だけでない `restore`、`-n` / `--dry-run` の無い `clean`) と、指名しないステージ (`add -A` / `--all` / `-u`、作業ディレクトリ・リポジトリのルート・その上を指すパス (`.`、`./`、`..`、`:`、`:/`、`:(top)` など)、`commit -a`) を拒否する。`checkout -b` と `checkout <branch>` は通す。`-am` のような結合したフラグは1文字ずつ読み、値を取るフラグ (`-m` など) の後ろは値として扱うので `commit -ma` や `-m "... -a ..."` は拒否しない。値を続けて書く形しか無いフラグ (`commit` の `-S[<keyid>]` / `-u[<mode>]`) は次の語を値として読まない (`commit -S -a` は拒否する)。(2) 主ツリーを別のセッションが直近 (`AIDD_MAIN_TREE_TTL_MINUTES`、既定 30 分) に使っているとき、相手ごとに1回だけ worktree への移動を促す。警告済みの記録は相手の占有が失効したときだけ消すので、相手が使い続けている間は再び警告しない。`session_id` は resume や compact の前後で同じと保証されていないため、拒否にはしない。(3) `gh issue create` を、同じセッションで直近 (`AIDD_ISSUE_SEARCH_TTL_MINUTES`、既定 30 分) に同じリポジトリに対して実行した `gh issue list --search` の後ろに置く (無ければ拒否)。リポジトリは `-R` / `--repo` (グループの前に置いた形も含む)、無ければ cwd の `origin` で決める (別のリポジトリの検索で起票が通らないようにするため)。検索の記録は PostToolUse で行う。`gh -R <repo> issue create` のようにグループの前に置いた `-R` / `--repo` も読み飛ばして判定する。settings.json 側の `if: Bash(gh *)` のようなフィルタはシェル展開を含むコマンドを取りこぼす実測があるため付けず、スクリプトの中で判定する。前置のラッパーは `AIDD_COMMAND_WRAPPERS` で足せる。状態は `~/.claude/aidd/main-tree.json` と `issue-search.json` に置く (#21)
- `/aidd:issue-split`: `gh issue create` の前に `gh issue list --search` で重複を確かめる手順を足した。上の (3) の判定で、最初の起票が必ず拒否されて1往復増えていたため (#21)

## 0.31.0 (2026-09-30)

- `tool-reminder.sh`: `gh pr create` の直前に、PR のブランチが基点ブランチに対してコードを変更しているのに `.aidd/autonomous-review/` にそのブランチの証跡 (`state.json` の `head` か `head_sha` / `head_sha_after_fixes` が一致するもの) が無ければ警告する。拒否はしない。証跡は `git worktree list` の全 worktree (主ツリーを含む) から探す (`/aidd:autonomous-review` は実行した worktree に証跡を書くため、PR を出す場所と一致するとは限らない)。`/aidd:autonomous-review` は PR の前に回す前提だが、手順書だけでは順序を守らせられなかったため。docs だけの変更では鳴らさない (毎回鳴る警告は読まれなくなる)。警告には変更ファイルの一覧を出し、docs だけのつもりのブランチに別ブランチのコミットが混入していることに気づけるようにした。対象は cwd の HEAD ではなく `--head` のブランチにする (worktree から PR を出すと cwd は別のブランチを指していることがある)。基点ブランチ・警告しないパス・一覧の上限・無効化は `AIDD_REVIEW_BASE` / `AIDD_REVIEW_SKIP_PATHS` / `AIDD_REVIEW_LIST_LIMIT` / `AIDD_DISABLE_REVIEW_BEFORE_PR` で設定する。基点ブランチは `--base`、`AIDD_REVIEW_BASE`、`origin/HEAD` の順に決め、どれも無ければ `main`、次に `master` を試す。どれも解決できなければ、確認しなかったことを1行で伝える (黙って通すと、証跡の確認が働いていないことに気づけないため)
- `tool-reminder.sh`: 判定を集めて最後に1回だけ出力する形にし、1回の起動で複数の判定が当たっても JSON 1つにまとめる (後続の拒否系の判定と注入文を1つの応答で両立させるため)。コマンドは shlex で分割し、`&&` / `;` / 改行で連結した各コマンド、`cd` と `git -C` による作業ディレクトリ、前置のラッパー (`rtk` など)、ヒアドキュメントの本文、`#` のコメント、`if` / `then` / `do` / `{` / `!` などの後ろに置いたコマンドを見分ける。コメントはシェルと同じく引用符の外で語の先頭にある `#` から行末までとし (`cd /x#y` の `#` はコメントではない)、コメントの次の行は別のコマンドとして判定する。引用符の中で触れただけのコマンドには反応しない。git の判定は hook 入力の `cwd` を基準にする (worktree の中では `CLAUDE_PROJECT_DIR` がメインのチェックアウトを指すため)。トークン最適化設計の方針4どおり1本の dispatcher のままで、コマンド (`tool_input.command`) に語としての `git` / `gh` が無い入力は python を起動せずに終わる。入力全体ではなくコマンドだけを見る (`cwd` や `transcript_path` に `git` / `gh` を含むプロジェクトで、毎回 python を起動していたため) (#19)

## 0.30.0 (2026-09-30)

- `model-selection` skill: 報告に使ったモデルを書く前に、実際に渡した `model` 引数を見る手順を追加。あわせて「デフォルトは継承」を実際の決まる順序 (`model` 引数 → agent 定義 → `CLAUDE_CODE_SUBAGENT_MODEL` → メインループ、fork は親のモデル) に直した。aidd の agent は定義で model を固定しており省略しても継承されず、弱いモデルのレビューは「指摘なし」で返り、意図したモデルで走らなかったことが出力に現れないため (#23)
- `review-loop` skill: サブエージェントの「全件確認した」を、入力のトークン概算と完了通知の `subagent_tokens` の比較 (固定分があるため入力が大きいときだけ) と、反証が書かれていそうな数件の現物確認で確かめる手順を追加。キーワード判定を全件確認として報告することがあるため (#23)

## 0.29.1 (2026-09-30)

- `autonomous-review.md`: 異種レビューを失ったまま進む経路を塞いだ。(1) codex はサンドボックス内で起動に失敗しても exit 0 で空の応答を返すため、終了コードや stderr の有無ではなく、`-o` (`--output-last-message`) で書かせた最終メッセージが JSON 契約どおりにパースできたかで成否を決め、できなければ `human_required` にする。成功時にも stderr に出る `WARNING: proceeding, ...` は失敗扱いしない。(2) 引数でプロンプトを渡しても stdin が開いていると入力待ちで止まるため、codex の呼び出しはすべて `< /dev/null` で起動し、Bash ツールの `timeout` パラメータで上限を付ける (macOS に `timeout` コマンドは無い)。起動前に `codex --version` で版を、`codex login status` でログイン状態を確かめる。(3) cwd から過去の run の `.aidd/` を読めると前回の結論をなぞるため、codex はラウンドごとに `git archive <対象のコミット> -- . ':(exclude).aidd'` でリポジトリ外に展開した `.git` の無いスナップショットで `--skip-git-repo-check -C` 付きで起動する (worktree は `.aidd/` を消しても共有オブジェクトから読めるため使わない)。ローカル差分は `git apply` でスナップショットに当て、ファイル・行の存在確認は変更後の内容で行う。スナップショットはそのラウンドの現物検証後に削除する。`state.json` は `schema_version` を `2` にし、スナップショットの記録を `rounds[].snapshot` に置いた (`worktree` は品質ゲート用だけ)。証跡の拡張子は `.txt` にした (`*.log` は一般的な `.gitignore` に当たり `git add <dir>` から無言で落ちる)。どの経路でも、同一モデルの自己レビューへ落ちたまま `approved` が出うるため (#22)

## 0.29.0 (2026-09-09)

- `CLAUDE.md.template`: コメントの置き場所の規約を同梱。「コードには How、テストコードには What、コミットログには Why、コードコメントには Why not」を原則とし、コメントは Why not だけを書く (排他) ことと、実況型・変更履歴・タスクID参照の違反例を各1行で添える。参考記事の実測では抽象原則だけの版は効果が半分で、具体的な違反例の列挙が効いたため両方を入れる。skill / hook 化はしない (実装フェーズのほぼ全タスクで発火し、常時注入と hook 起動を増やすため) (#6)

## 0.28.0 (2026-09-09)

- `session-start.sh`: 不明点の確認指示を経路非依存の文言にした。従来は `AskUserQuestion` を名指ししていたため、非対話 (print モード、スケジュール実行) や監督下のサブエージェントでは、答える人間がいないツールへ誘導していた。対話セッションなら AskUserQuestion、そうでなければ親・オーケストレーション層への返答、どちらも無ければ前提を最終報告に明記する、という形に変更。README にも非対話・監督下のセッションでの扱いと `AIDD_DISABLE_CLARIFY_NUDGE=1` の使いどころを追記。常時注入なので1文に収め (トークン最適化設計の方針6)、`tests/session-start-test.sh` に長さの上限検証を追加した (#8)

## 0.27.1 (2026-09-09)

- `adr.md`: 採番手順を追加。チェックアウト中の `docs/adr/` だけでなく、ローカル全ブランチ・`origin/HEAD` (未設定なら `git symbolic-ref` で検出して手順を委譲)・(並行作業がある場合は) 未マージのリモートブランチから既存番号を集め、その最大 +1 を使う。worktree / ブランチを並行させると同じ番号が二重に生まれ、番号は本文中と他 ADR から参照されるため後からの振り直しが高コストだったため。番号を捨てて slug だけにする代替案とその不採用理由もコマンド内に残した (#12)

## 0.27.0 (2026-09-09)

- `autonomous-review.md`: `state.json` のキーを型・必須・意味の表として固定し、`schema_version` を導入。同じ概念への別名 (`head_sha_at_start` / `findings_summary` / `worktree_isolation` など) を禁止し、`reviewer_version` / `reviewer_command` / `final_decision_reason` / `worktree` を正規キーに昇格。必須キー欠落・値域外の書き込みは `failed` とする。run を横断した証跡集計ができなかったため (#11)
- `autonomous-review.md` / `review-loop` skill: `deferred` の追跡先 (確定した issue 番号、または `.aidd/review-dismissed.md` への理由つき追記) をループの終了条件に加えた。どちらも満たさない `deferred` は `tracking: unresolved` として `human_required` とし、`auto_merge_eligible` にしない。判定した時点で指摘が証跡の中に消えていたため (#10)

## 0.26.0 (2026-09-09)

- `autonomous-review.md`: レビュー担当の verdict に関わらず、差分の性質に応じた観点別レビューを条件付きで追加する。例外捕捉・既定値フォールバック・空値返却を含む差分では `aidd:reviewer` にエラーハンドリング観点を、信頼境界を跨ぐ差分では `aidd:security-reviewer` を実行し、該当分が未実行なら `auto_merge_eligible` にしない。単一レビュー担当の `approved` を網羅性の根拠にできないため (#9)
- `usage-log.sh`: 起動の記録経路を、行頭が `/aidd:<name>` のプロンプト (UserPromptSubmit) と Skill ツール経由 (PreToolUse、matcher `^Skill$`) の2つに定めた。プラグインの hook はサブエージェント内でも発火するため (CLI 2.1.266 で実測、2.1.76 では発火しないとの報告あり)、Skill 経路でサブエージェント起動も拾える。自由記述から `aidd:<name>` を拾う方式は、1回の起動が4回計上される (親プロンプト・Agent 起動・サブエージェントの Skill 呼び出し・task notification) ため採らない。hook 入力は argv ではなく stdin から読み、ARG_MAX 超のプロンプトで記録が無言で落ちないようにした。計上対象を `commands/` と `skills/` の実在名に限定し、旧版が残した `prompt_log` (プロンプト先頭120文字) を hook 実行時に削除する (#7)

## 0.25.6 (2026-08-22)

- `autonomous-review.md`: `--base` / `--head` / `--reviewer` が未指定でも即終了せず、AskUserQuestion で未指定項目だけを決めてからレビューを始める。作業ツリー差分が空のときもブランチ比較へ切り替えを尋ねる

## 0.25.5 (2026-08-03)

- `autonomous-review.md`: `--reviewer claude` を追加し、同一モデル自己レビューを既定の Codex 異種AIレビューの代替として選べるようにした。未指定時は従来どおり `codex`。`--reviewer claude` 時の最終判定は常に `human_required`（`auto_merge_eligible` 不可）

## 0.25.4 (2026-08-03)

- `autonomous-review.md` / `design-review.md`: `argument-hint` の複数 `[...]` をクォートし、フロントマター YAML のパースエラーを修正

## 0.25.3 (2026-08-01)

- `infra-audit.md` を追加: 利用側プロジェクトの静的解析(複雑度制御)・重複/未使用コード検出(jscpd/knip)・多OS CI の導入状況を診断する新規コマンド。`doctor` が aidd 自身を診断するのに対し、こちらは利用側プロジェクトの品質ガード導入状況を対象とする (読み取り専用、設定ファイルの生成・編集は行わない)

## 0.25.2 (2026-08-01)

- `autonomous-review.md`: `--base <branch> --head <branch>` を追加。任意の2ブランチ間の三点差分を、現在の作業ツリーを変更しない一時worktreeでレビュー・品質ゲートの対象にできるようにした

## 0.25.1 (2026-08-01)

- `autonomous-review.md` を追加: Codex の read-only 異種AIレビュー、`aidd:refuter` による現物検証、最大3ラウンドの最小修正、検出済み品質ゲート、リスク別の自動マージ可否判定をローカルで統合。実行証跡は消費側 `.aidd/autonomous-review/<実行ID>/` に保存し、push・PR作成・マージは行わない
- `tests/autonomous-review-contract-test.sh` を追加し、レビュー担当の失敗時の `human_required`、構造化出力、品質ゲート、リスク判定、ローカル証跡の契約を検証

## 0.25.0 (2026-07-18)

重複した運用機能を整理し、常時コンテキストと不要な reviewer 起動を削減。

- `parallel-investigation` skill を削除し、並列調査は `superpowers:dispatching-parallel-agents` と `scout` agent に一本化
- `review-loop` を終了条件・severity・棄却済み指摘の持ち越しに縮小。静的検査・反証・修正手順は既存の specialist skills / agents を参照
- `retro`、`usage-log.sh`、`session-start.sh` から prompt history と20セッション nudge を削除。利用統計と陳腐化確認だけを維持
- `design-perspectives` から OWASP セキュリティ観点を削除。信頼境界を跨ぐ設計のセキュリティレビューは Agent 6 (STRIDE) に一本化

## 0.24.0 (2026-07-18)

通常利用時のトークン・hook 実行負荷を削減し、深いレビューが必要な場合の経路を明示化。

- `design-review.md`: `--depth=standard|deep` を追加。standard を既定とし、high/mid がない場合の refuter、裁定対象がない場合の arbiter を起動しない。詳細な severity・読了規約は agent 定義へ集約
- `agents/reviewer.md`: 指摘なしの出力を読了状況を含む1行に固定
- `agents/refuter.md`: 指摘、引用箇所、必要最小限の関連パスだけを入力とする契約を追加
- `tool-reminder.sh`: 3本の Bash hook を event-aware dispatcher へ統合。対象外コマンドは出力なしで終了
- `usage-log.sh`: `/aidd:*` の利用統計は維持し、全プロンプト履歴の保存を `AIDD_PROMPT_LOG=1` の opt-in に変更
- `session-start.sh`: 常時注入を短文化。`retro` は prompt history がない場合も集計・陳腐化確認を継続

## 0.23.0 (2026-07-18)

トークン効率の改善 (hooks の誤発火・冗長注入の削減と、design-review パイプラインの不要 dispatch の削減)。

- `pr-sync-reminder.sh` / `commit-reminder.sh` / `gh-language-reminder.sh`: stdin 全体ではなく `tool_input.command` のみをマッチ対象に変更。PostToolUse の stdin にはツール出力も含まれるため、"git push" を含む任意の出力 (ファイル閲覧・git log 等) で誤発火していた
- `clarify-nudge.sh` を廃止し、AskUserQuestion 確認指示を `session-start.sh` のセッション1回注入に統合 (恒常指示の毎プロンプト再注入は約45トークン×全プロンプトの無駄)。opt-out 変数 `AIDD_DISABLE_CLARIFY_NUDGE` は継続
- `session-start.sh`: 注入メッセージから agent 紹介を削除 (system prompt の agent 一覧と重複)
- `commit-reminder.sh`: staged 変更が docs/*.md/*.txt のみの場合は注入自体をスキップ (「docs-only なら省略可」の判断をモデル側に委ねない)
- `design-review.md`: 反証を生き延びた high/mid が0件の場合は arbiter (opus) を起動せず low 一覧を直接報告するショートカットを追加 (Agent 5 起動時・agent 間矛盾時は適用しない)
- `review-loop/SKILL.md`: 手順2の静的検査結果は要約のみ dispatch に含める (全量ログ渡しを禁止)。description を圧縮
- `agents/source-verifier.md` / `agents/security-reviewer.md`: description を圧縮 (毎セッション system prompt に常駐するため)。source-verifier のコスト注意書きは本文へ移動
- 深刻度ルーブリックの二重管理 (review-loop ⇔ design-review) は確認の結果、既に正典参照+最小埋め込みの形のため変更なし

## 0.22.0 (2026-07-18)

design-review パイプラインの精度を測定する評価ハーネスを追加 (これまで refuter・opus arbiter 等の各段の寄与が未検証だったギャップへの対応)。

- `commands/eval.md` を追加: `/aidd:eval` が `tests/eval/cases/` のゴールデンセットに design-review を通常経路 (並列 dispatch → refuter → arbiter、ショートカット禁止) で実行し、正解キーと意味照合して採点。指標は 検出率 / 反証誤棄却 / 深刻度一致 / デコイ誤検出 / セキュリティ条件起動。結果は `tests/eval/results/YYYY-MM-DD.md` に version 付きで保存し、直近結果と比較する
- `tests/eval/cases/` にシード欠陥入り設計書3件 (structure / data-error / security) を追加。structure には読了プロトコル検証用のデコイ (後半の決定事項で解決済みの論点)、security は Agent 6 の条件起動自体を測定対象に含む
- `tests/eval/keys/` に正解キー3件を追加 (欠陥ID・該当セクション・期待深刻度・一致判定基準)。汚染防止のためケースと別ディレクトリに分離し、レビュー完了まで読まない運用をコマンドに明記
- バージョン間比較の分母を「コアシード」(ケース作成時の意図的シード) に凍結。評価で昇格したキーは「昇格シード」として拡張検出率のみに数える (キー成長で比較が壊れるのを防ぐ)
- README 運用ルール6を追加: レビューパイプラインのプロンプト (design-review / refuter / design-arbiter / security-reviewer / reviewer) を変更するリリースは、リリース前に `/aidd:eval` を実行し結果を残す

## 0.21.0 (2026-07-17)

0.20.0 で design-review が出せるようになったセキュリティ指摘を、テスト観点まで流す受け皿を追加 (設計指摘 → 検証テストの導線の断絶を解消)。

- `test-perspectives.md`: 7番目の分類「セキュリティ (条件付き)」を追加。変更が信頼境界 (外部入力・認証認可・秘密情報・外部公開エンドポイント、design-review Agent 6 と同一条件) に触れる場合のみ出力し、design-review のセキュリティ指摘・`.aidd/design-perspectives.md` を入力として対策の検証観点 (認可・入力検証・エラー情報量・ログマスク) を must 付きで挙げる。触れない変更では分類自体を出力しない
- `test-perspectives.md`: 負荷・性能テストはコミット単位の観点に馴染まないためスコープ外と明記 (必要時は別途計画の1行を出力)

## 0.20.0 (2026-07-17)

セキュリティ・可観測性レビューの体系化 (Perspective-Based Reading / チェックリスト読解の実証知見に基づく「具体的観点の付与」)。0.17.1 の委譲ポインタ (忘れ防止) を、再現可能なレビュー手段に引き上げる。

- `templates/design-perspectives.md.template` を追加: OWASP ASVS 5.0 の設計段階に関わる章 (V1/V2/V6/V7/V8/V12/V13/V14/V16) から抜粋したセキュリティ観点 + 可観測性観点 (SLI 定義・Golden Signals・trace ID・障害シナリオのログ追跡可能性)。`.aidd/design-perspectives.md` にコピーして Agent 4 の観点として使う
- `agents/security-reviewer.md` を追加 (sonnet): 信頼境界を跨ぐデータフローに STRIDE 6カテゴリを機械的に適用する脅威レビュー agent。攻撃経路を具体的に構成できる懸念のみ high/mid で報告し、信頼境界のない設計は「該当なし」で終了
- `design-review.md`: 信頼境界を跨ぐ設計で security-reviewer を **Agent 6** として条件起動 (判定はメインループの意味判断、`--security` で強制・`--no-security` で抑止)。指摘は既存の refuter → arbiter パイプに合流。セキュリティ委譲節を役割分担 (Agent 6 = 設計の STRIDE、`/security-review` = 実装後のコード監査) に書き換え
- `agents/refuter.md`: セキュリティ指摘の反証規則を追加 — 攻撃経路が構成不能である現物証拠のみ反証成立。「攻撃されにくい」「フレームワークが守る (現物未確認)」は反証と認めず、反証の過程で回避手順を構成できた指摘は手順付きで存続
- 既知事項: `.aidd/design-perspectives.md` (Agent 4) と Agent 6 の指摘が重複しうるが、dedup は arbiter の既存責務で吸収する

## 0.19.0 (2026-07-17)

- `session-start.sh`: 20セッションごとの retro nudge に、`usage.json` から集計した aidd コマンド使用回数上位5件と繰り返しプロンプト最大2件を10行以内で注入。`jq` 不在・集計失敗時は従来の提案文へフォールバック
- `docs/adr/0001-retro-nudge-summary-injection.md`: 自動レポート化 scope 外決定を nudge 時の縮小サマリに限って変更し、cron・ダッシュボードによるフル自動化は引き続き採らない理由を記録

## 0.18.0 (2026-07-17)

- `review-loop/SKILL.md`: ユーザー承認で棄却した指摘を `.aidd/review-dismissed.md` に対象ドキュメント・要約・理由・日付付きで追記保存し、次セッションの初回 dispatch から再報告禁止として渡す手順を追加
- `design-review.md`: `.aidd/review-dismissed.md` を開始時に読み込み、削除済み・大幅改訂済みの対象のエントリを除外できるようにした

## 0.17.1 (2026-07-17)

- `design-review.md`: 外部入力・認証認可・秘密情報・外部公開エンドポイントを扱う設計では、レビュー結果末尾で `/security-review` の実行を推奨する委譲ポインタを追加（標準6観点・agent 分担は不変）
- `design-review.md`: 運用観点に、障害調査・性能分析を成立させるログ設計・メトリクス設計を明記
- `design-review.md`: セキュリティ観点を常設したいプロジェクト向けに `.aidd/design-perspectives.md` への追加を案内

## 0.17.0 (2026-07-17)

Integrate with the new stdd plugin (scientific test-design method catalog, split out of the aidd domain the same way uidd was): aidd keeps perspective listing and method-applicability flags; derivation procedures and citations live in stdd.

- `test-perspectives.md`: the 境界値 category now flags perspectives with "BVA適用" (ordered values: numeric ranges, lengths, dates) or "ECP適用" (inputs partitionable into valid/invalid classes) — flag judgment only, derivation steps and sources stay in stdd
- `test-perspectives.md`: point case derivation to stdd's `/stdd:test-design`, which takes the saved perspectives file as input (only when stdd is installed)
- README: add a uidd-style one-line pointer to stdd (no duplicated assets; aidd owns perspectives + flags only)

## 0.16.0 (2026-07-14)

Move review-unit splitting upstream: 0.15.0 added a reactive "consider splitting" note to review-loop; this release makes the split decision at design completion, before any PR exists.

- Add `commands/issue-split.md`: split a design into independently mergeable PR-sized units (vertical slices only, ~5 changed files each, boundaries taken from the design's component/responsibility section), present the plan, and create GitHub issues via `gh` only after AskUserQuestion approval (Japanese title/body with design-doc path, scope, done criteria, and dependencies); falls back to plan-only when `gh`/GitHub is unavailable; session-level task breakdown stays with superpowers:writing-plans
- `design-doc.md`: after saving, estimate implementation size from the design (heuristic: >5 changed files or 2+ independently mergeable units) and suggest `/aidd:issue-split` when over the threshold

## 0.15.0 (2026-07-14)

Review-accuracy improvements for review-loop / design-review, backed by external evidence (Anthropic Code Review's verify stage, adversarial refutation research, an industrial false-positive study, LLM-as-a-judge bias research, Google's Small CLs guide).

- Add `agents/refuter.md` (sonnet): adversarial verifier whose job is to disprove high/mid findings against the actual target, not confirm them; refutation requires evidence from the target ("unlikely" does not count), and only findings that survive are promoted
- `design-review.md`: insert a refutation stage between reviewers and arbiter — high/mid findings pass through aidd:refuter, refuted ones are discarded and reported separately with reasons (low findings and source-verified Agent 5 results skip the stage); accept a rejected-findings list in `$ARGUMENTS` and instruct reviewers not to re-report identical findings
- `skills/review-loop/`: carry rejected findings (refuted or mismatching the actual file, with reasons) across rounds as a "do not re-report" list included in each dispatch; re-reported rejected findings do not count toward the termination criterion; verified high/mid findings get a refutation attempt (via aidd:refuter or manually) before being fixed
- `skills/review-loop/`: add a concrete severity rubric for the canonical high/mid/low vocabulary (high = ships real damage: data loss/corruption, security, production outage; mid = correctness/maintainability impact with a workaround or limited blast radius; low = style/preference/improvement ideas) — severity variance directly destabilized the termination criterion, which counts high/mid findings
- `skills/review-loop/`: run the project's static checks (lint/typecheck/tests, whichever exist) before each round's dispatch and include the results; machine-detectable issues are delegated to static checks, not reported as review findings
- `skills/review-loop/`: when high/mid findings keep piling up every round, consider splitting the review unit before running more rounds (per Google's Small CLs guidance)
- `design-review.md`: embed the same severity rubric in the reviewer dispatch instructions (canonical copy lives in review-loop; keep in sync); instruct the arbiter to re-rank each finding against the rubric independently, not by description length or presentation order

## 0.14.0 (2026-07-13)

Lessons from a review-fix loop session in a consuming project (review findings applied blindly broke a framework's internal load path; mock-heavy tests missed it; review rounds had no stop condition).

- Add `skills/review-loop/`: decide the termination criterion before starting review-fix rounds (default: zero high/mid findings for 2 consecutive rounds); treat reviews as sampling that never converges to zero findings; read the framework implementation before applying suggestions that touch framework base classes; delegates per-finding handling to `superpowers:receiving-code-review`
  - Canonical severity vocabulary: high/mid/low (same scale as design-review/design-arbiter), with a translation table for external vocabularies (Critical/Important/Suggestion/Nit, Google's blocking/`Nit:`); sorting and termination judgment always use the canonical terms
  - Read-completion protocol for code-diff rounds run outside design-review: dispatched review agents must read all diff hunks plus surrounding context, attach file:line to findings, and report read-completion status; high/mid findings must be verified against the actual file with Read before applying (agent line numbers/function names can hallucinate)
- `test-perspectives.md`: add 6th category **フレームワーク結合** — framework/ORM base-class overrides and implicitly-invoked paths require at least one mock-less real-path test as must

## 0.13.0 (2026-07-12)

Team-readiness release: no functional changes to commands/agents/skills.

- **Breaking**: rename marketplace `aidd-local` → `aidd`. Existing installs must re-add: `/plugin marketplace add chun-mura/aidd` then `/plugin install aidd@aidd`
- Add MIT `LICENSE`; `plugin.json` gains `homepage`/`repository`/`license`/`keywords`; marketplace entry gains `category`/`tags`
- Hooks opt-outs: `AIDD_DISABLE_USAGE_LOG=1` disables prompt logging (`usage-log.sh`), `AIDD_DISABLE_CLARIFY_NUDGE=1` disables the per-prompt nudge (`clarify-nudge.sh`)
- Add `templates/team-settings.json.template`: project-scoped auto-install via `extraKnownMarketplaces` + `enabledPlugins`
- Add CI (`.github/workflows/validate.yml`): shellcheck on hook scripts + `claude plugin validate --strict`
- README: document runtime prerequisites (macOS/Linux, bash/python3/gh), consuming-project directory conventions, hook write targets and opt-outs, and the dependency compatibility policy for superpowers / pr-review-toolkit

## 0.12.0 (2026-07-10)

- `design-review.md`: prevent partial-read false findings on large doc sets
  - Reviewer agents must read assigned files in full, check later sections (decision log / revision history) before reporting "unresolved" issues, and report read-completion status
  - Split dispatch across multiple agents per perspective when the target exceeds ~5 files or ~3000 lines total; cross-file consistency perspectives still see the full file list
  - Arbiter discards findings tied to files an agent could not fully read, and quarantines "unresolved"-type findings lacking evidence of decision-log verification

## 0.11.0 (2026-07-09)

- Add `hooks/scripts/pr-sync-reminder.sh` (PostToolUse): after `git push`, remind to refresh the open PR's title/body via `gh pr edit` when the pushed commits changed its scope

## 0.10.0 (2026-07-09)

- Add `hooks/scripts/gh-language-reminder.sh` (PreToolUse): inject "write GitHub issue/PR titles and bodies in Japanese" before `gh pr/issue create|edit` runs

## 0.9.0 (2026-07-09)

- Add `agents/source-verifier.md` (sonnet, WebSearch/WebFetch/Read): verify externally checkable claims in design docs (technology-choice rationale, API/spec assertions, version compatibility, security recommendations) against trusted sources
- `design-review.md`: opt-in `--verify-sources` flag dispatches source-verifier as Agent 5; arbiter treats only 反証あり as ranked findings, 未確認 as informational

## 0.8.0 (2026-07-09)

- Add `skills/adr-recall/`: surface conflicting ADRs before architectural changes
- Add `hooks/scripts/usage-log.sh`: log aidd command usage and prompt history to `~/.claude/aidd/usage.json` for data-driven `/aidd:retro`
- Add `commands/design-sync.md`: detect drift between `docs/design/` and implementation; `design-doc.md` now writes a `status` frontmatter field
- `test-perspectives.md` now persists output to `docs/test-perspectives/`; `commit-reminder.sh` skips the reminder when a fresh file exists
- `design-review.md` supports project-specific perspectives via `.aidd/design-perspectives.md` (Agent 4, additive only)
- Add `commands/doctor.md`: diagnose aidd/superpowers install state, version drift, and hook prerequisites

## 0.7.0 (2026-07-08)

- session-start hook: warn (non-blocking) when superpowers plugin is not detected in installed_plugins.json
- README: document superpowers as a required companion plugin, add install step

## 0.6.0 (2026-07-08)

- Add `commands/retro.md`: periodic stocktake for promotion candidates, hook/skill friction, and staleness
- session-start hook: track session count in `~/.claude/aidd/state.json`, nudge toward `/aidd:retro` every 20th session

## 0.5.0 (2026-07-08)

- Add UserPromptSubmit hook (clarify-nudge): standing "ask via AskUserQuestion instead of guessing" instruction, replacing the manually typed one
- design-doc / adr: confirm design-affecting ambiguities via AskUserQuestion before writing

## 0.4.0 (2026-07-08)

- Add `commands/design-doc.md`: generate design docs into docs/design/, sections aligned 1:1 with design-review perspectives, volume auto-scaled to change size
- Add `commands/adr.md`: architecture decision records into docs/adr/, one decision per ADR
- superpowers-usage.md: add asset-form guide (skills/hooks/commands/docs) and adjacency rules for superpowers overlap

## 0.3.0 (2026-07-08)

- Add `agents/design-arbiter.md` (opus): design-review integration/arbitration now always runs on opus, independent of the main-loop model (fixes shallow arbitration when running sonnet as the main model)

## 0.2.0 (2026-07-08)

- Convert passive docs into auto-triggering skills: `skills/model-selection/`, `skills/parallel-investigation/` (former `docs/tips/model-selection.md`, `docs/patterns/parallel-investigation.md`)
- Remove `docs/tips/context-management.md` (generic process knowledge — superpowers territory)
- Add hooks: SessionStart asset nudge, PreToolUse `git commit` reminder for test-perspectives
- `design-review` now dispatches 3 reviewer agents in parallel instead of running inline
- `test-perspectives` output now feeds superpowers:test-driven-development
- Templates: add AI-operations section to CLAUDE.md.template, note `/fewer-permission-prompts` in templates README

## 0.1.0 (2026-07-08)

- Initial release: commands (design-review, test-perspectives), agents (scout, reviewer), templates, tips
