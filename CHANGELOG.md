# Changelog

## 0.149.0 (2026-12-13)

- `design-review` を、メインが観点の一覧で直接レビューし、外部のサービス・API・ライブラリについての記述があれば `source-verifier` を既定で起動する形にした。外部の事実をめぐる食い違いは source-verifier の引用付きの判定に従い、high/mid だけ `refuter` で反証する。`--depth`・`--verify-sources` と、`reviewer`・`security-reviewer`・`design-arbiter` の3 agent を削除した (設計: `docs/superpowers/specs/2026-12-13-slim-design-review-design.md`)
- 利用側の移行: `--depth`・`--verify-sources` を付けた呼び方は、無くなったフラグとして読み捨てられる。`aidd:reviewer` などを直接呼んでいた場合は general-purpose のサブエージェントに替える

## 0.148.0 (2026-12-12)

- issue・PR・md の文章量を、文字数の上限ではなく何を書くかで絞るようにした (#385)。`templates/CLAUDE.md.template` に書き方の節 (1行目で何をしたか分かる、本文は「なぜ」と「どう確かめたか」、型の節や繰り返しの要約で埋めない) を、`issue-split` に本文の各項目は1〜3行で詳細は設計書へのリンクで済ませることを、`adr` に規模で量を決める決まりを足した
- 利用側の移行 (急がなくてよい): CLAUDE.md をテンプレートから作った場合は「issue・PR・md の書き方」の節を写す

## 0.147.0 (2026-12-05)

- 退役する uidd に代えて、`issue-implement` の起動確認に UI の検証 (画面を操作してスクリーンショットで確かめ、利用側の VRT・a11y・Storybook のテストがあれば実行する) を足し、`test-perspectives` に UI を変える差分のときだけ出す分類 (WCAG 2.2 の6項目の値を合否にする) を足した。`docs/guides/project-setup.md` に UI の検証に使う公式の手段の節を足し、README と運用ルール4から uidd を外した (#365)

## 0.146.0 (2026-12-05)

- 退役する stdd から、テスト設計の手法の選び方と導出表の形・規則を `test-perspectives` の `references/derivation-table.md` に移し、BVA・ECP の印を付けた must の観点だけ導出表まで書くようにした。`issue-implement` から `/stdd:test-design`・`/stdd:mutation-check` を外し、利用側に mutation のツールがあれば変更範囲で回して生き残った mutant を報告する段を 5 に足した。README・運用ルール4からも stdd を外した (#364)

## 0.145.0 (2026-12-05)

- 退役する reqd から、曖昧さの観点表と severity の定義を `issue-implement` の `references/ambiguity-severity.md` に移し、「2. 曖昧さの3分類」から読むようにした。high は3つ目 (仕様の選択が残る) として扱う。原要件の出典から reqd の要件定義書を外し、`tool-reminder.sh` のローカルパス検査の対象から `docs/requirements/` を外した。README の他プラグインの表と運用ルール4からも reqd を外した (#363)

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

- 利用の少ない資産と superpowers と重なる資産を削除した (#347): `doctor`・`asset-audit`・`incident-retro`・`retro`・`issue-select`・`knowledge-proposal`・`parallel-coordinator`・`review-loop`、`usage-log.sh` とその配線、資産一覧 (`asset-index.json`・生成スクリプト・`write-guard.sh` の重複案内・prompt 型 hook の雛形)、`learnings.py` と `tool-reminder.sh` の台帳の検査、`issue-outcome.py`、`redact-local-paths.py`、`aidd-hook-log.sh`、`docs/assurance/contract.md` と雛形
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

- `autonomous-review`: 同種・系列不明の独立レビューで適格にできる「評価した範囲」に、eval impl 版 4 の結果 (`tests/eval/results/2026-12-04-impl.md`) どおり `claude-opus-5-5` × Java (`.java`)・C# (`.cs`)・C++ (`.cpp`・`.hpp`)・Go (`.go`) × 7種類の28組を足した (#315)。評価表を評価記録ごとの行にして「評価した言語」の列を足し、`report.md` に言語ごとの評価記録を、`within` が `true` の run では依った行ごとに `residual_risks` を書くようにした。`state.json` の版は 9 のまま
- `tests/autonomous-review-contract-test.sh`: opus の行が v3 と v4 の2行であること、各行の7種類・言語・CLI の版・規模・rubric の版と結果ファイル、7言語の評価した言語の文と範囲の外の拡張子 (`.php`・`.h`・`.cc`・`.cxx` を含む)、言語の混在の決定、当たった行の記録、表の後の段落に3言語だけの旧文言が無いこと、PHP が表と言語の文に無いこと、版 4 の根拠と残存リスクを確かめる
- `tests/command-contract-test.sh`: autonomous-review の評価した言語と rubric の言語と拡張子の表の照合を、Java・C#・C++・Go を加えた7言語に広げた (PHP は照合しない)

## 0.128.0 (2026-12-04)

- `autonomous-review`: `--reviewer claude` (既定のレビュー担当) が Claude Code 2.1.336 で毎回止まっていたのを直した (#287)。組み込みのプラグイン `cc-plugin-verbs` を名前・`path: builtin`・`source` の完全一致で許可リストに足し、`rate_limit_event` と `thinking_tokens` の許すキーに `written_at` を足した
- `tests/autonomous-review-contract-test.sh`: 2.1.336 で実測した7つの組み込みのプラグインの一覧と、`written_at` の付いたイベントで `claude review: ok` になること、`cc-plugin-verbs` の名前でも `source` が `@inline` なら止まることを確かめる

## 0.127.0 (2026-12-04)

- `eval impl`: 既製品 (`code-review-high`) の抽出が照らす Bash の許す一覧に、Claude Code 2.1.336 の `/code-review` が使う4つの形 (`git log --format=`・`ls`・`cd`・`tail`) を、観測した形だけに狭めて足した (#286)。抽出のブロックは全セットの凍結に入るので、9セットを凍結し直す必要がある
- `eval impl`: 続けて、許す一覧に6つの形 (使い捨てのリポジトリを指す `git -C`・`git show <rev>:<path>`・`head`・`sed -n` の行指定と `p`・`find` の `-prune`・`-print` とエスケープした括弧・`2>/dev/null`) を狭く足した (#286)。リポジトリのコードを実行する `python3` は許さない。9セットを凍結し直した (3f0a187)
- `eval impl`: 既製品の抽出が照らす init の `plugins` に、組み込みの一覧に `cc-plugin-easel` (`cc-plugin-easel@builtin`) を1つだけ足した集合も通すようにした (#286、#287)。ほかの追加・組み込みの一覧の欠け・builtin でない source は今までどおり測定を止める。9セットを凍結し直した (e20043a)
- `tests/command-contract-test.sh`: 2.1.336 の `/code-review` 向けに足した Bash の形を使う複合コマンドが通ること、近いが許さない形 (作業コピーの外やサブディレクトリ、許さないオプションやリダイレクト、`sed -i`・`find -exec`・`python3` など) が失敗の試行になること、init の `plugins` は `cc-plugin-easel@builtin` の追加だけが通りほかは測定を止めることを確かめる

## 0.126.0 (2026-12-01)

- `eval impl`: 方式「既製品」として Claude Code 組み込みの `/code-review high` を測れるようにした (#280、設計 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の U2)。`methods.md` に行 `code-review-high` を足し、`# eval impl code-review repo:` (使い捨てのリポジトリと隔離した起動) と `# eval impl code-review extract:` (版・設定・`tool_use` などの確認と `scripts/code-review-findings.py` での変換) のブロックを足した。費用は `review_tool_usd` として `claude_usd` と分けて数える
- 設計書: U0 の結果と所有者の決定を反映した (P2 を代案の隔離に、Bash の複合コマンドの扱い、費用の数え方、cwd の記録ファイルを広げないこと)。設計のセキュリティレビュー (4ラウンド) の指摘で、settings の置き場所、2種類の sha256、キーチェーンの読み取りの確認 (P5 の追補)、`<trial-root>` の構成を足した。P5 の追補を実測し、サンドボックスの中の Bash からキーチェーンのサービスに問い合わせが届くこと (`Bash(security:*)` は `sh -c` の形を止めない) を `tests/eval/results/2026-12-01-code-review-probe.md` に追記した。所有者はこれを残存リスクとして受け入れた (2026-12-02)
- `tests/eval/impl/rubric.md`: 既製品の方式の行・失敗の理由 (予算切れ・変換できない・前提・`tool_use`・混入)・やり直しの回数・深刻度の読み替え (`source_severity` の `important` を blocker / major として数える)・版の規則・そろえきれない条件を足した
- `tests/command-contract-test.sh`: 偽の claude (テストの HOME の `~/.local/share/claude/versions/9.9.9`) と実物の git・perl・変換器で、repo と抽出のブロックを動かして確かめる (起動のフラグ・環境・settings、コミットメッセージ、正常な試行と凍結、失敗の判定の各種、U0 で出た複合コマンドがすべて通ること、混入、版の不一致と変換器の不具合で止まること、ケースの `CLAUDE.md`、凍結との不一致)。parse・spend・proposal-check の既製品のテストを、止まるものから新しい挙動に置き換えた

## 0.125.0 (2026-12-01)

- `eval impl`: ケースを言語ごとのセット (`tests/eval/impl/sets/{python,typescript,javascript}/`) と共通の対照 (`sets/shared/`) に分け、凍結・準備・費用・parse をセット単位にした (#278)。v3 の `tests/eval/impl/freeze.sha256` は消した (全セットの凍結は U4 で作る)。使い方は `/aidd:eval impl <set> [--method <記録名>[,...]] [ケース名]` で、`<set>` を省く・`shared` だけを指定する・知らない記録名を渡すと止まる
- `tests/eval/impl/rubric.md`: 版 4。候補を記録名 × (種類, 言語) ごとに、その言語のセットと同じ結果ファイルの `shared` の対照で決める規則に置き換え、記録名の単位で効く規則の範囲をそのセットと `shared` に絞り、方式の区分に「既製品」を足し、言語と拡張子の対応表 (第1波の5言語を含む) を足した。既製品の深刻度の読み替えと `code-review` の部分は U2 で足す
- `tests/eval/impl/methods.md`: 凍結の場所を `sets/<set>/freeze.sha256` に、試行名を記録名の一覧で読む規則に直した (parse と spend の挙動を変えたため)
- `tests/command-contract-test.sh`: キーの「言語」がセットのディレクトリと rubric の対応表に一致すること、ケース名が全セットを通して一意なこと、`shared` が対照の3件だけなこと、拡張子を rubric の表から読むこと、autonomous-review の評価した言語が表と同じなこと、v3 の配置が残っていないことを確かめる。偽のリポジトリで、凍結と準備のセット単位 (ほかのセットの keys の写しも止める)、`root` のブロック (セットの指定・`--method`・`<eval-root>/methods`・`shared` を飛ばす/止める)、提案の前の検査、parse と spend の記録名の読み方、キーが0件のときに準備と抽出が止まること、ほかのセットの keys のパスを抽出が拾うことを実際に動かして確かめる

## 0.124.0 (2026-12-01)

- `autonomous-review`: 同種・系列不明の独立レビューで適格にできる「評価した範囲」を、eval impl 版 3 の結果 (`tests/eval/results/2026-11-30-impl.md`) どおり広げた。`claude-opus-5-5` の行を、変更の種類 `feature_extension` を加えた7種類と、言語 JavaScript (`.js`) を加えた Python・TypeScript・JavaScript の21組にした。`state.json` の版を 9 にした
- `tests/autonomous-review-contract-test.sh`: 表の7種類・3言語と版 3 の評価記録、`feature_extension` の定義と `other` に残すもの、`.js` 以外の JavaScript の拡張子が範囲の外であること、fable が表に無いこと、組ごとの根拠の量と codex の版 3 の結果が残存リスクにあること、`state.json` の版 9 を確かめる

## 0.123.0 (2026-11-30)

- `autonomous-review`: `--reviewer` 未指定時の既定値を `codex` から `claude` (新しい `claude -p` のプロセスによる独立レビュー) に変えた。未指定時の AskUserQuestion でも `claude` を推奨として先に示し、回答がなければ `claude` を使う。所有者の決定による。#134・#238 で、適格の条件がモデルの系列の違いから独立レビューの成立と評価した範囲に変わり、`claude` でも `auto_merge_eligible` になりうるようになったため。`--reviewer codex` の起動・判定の規則と、同種・系列不明の run を評価した範囲に限る規則は変えていない

## 0.122.0 (2026-11-30)

- `knowledge-proposal` (新規): aidd-autopilot の run が成功した直後に、その run の成果物を根拠に、次の run の行動を変える知見を対象リポジトリの知識ファイル (`CLAUDE.md`・`AGENTS.md`・`docs/`) への追記案として JSON で返す。headless で動くのでモデルが起動でき (`disable-model-invocation` なし、gate なし)、質問せず、ファイルの編集・commit・PR はしない
- `tests/command-contract-test.sh`: `knowledge-proposal` をモデルが起動できる skill の許可一覧と絶対パスの規則の対象に足し、質問しないこと・信頼しないデータ・件数と量の上限・`change` の置き方・退けた指摘を候補にしないことの文言と、SKILL.md の JSON の例が autopilot との契約の形 (キーの集合と型、`change` の1行目が `#` で始まること) に合うことを確かめる

## 0.121.0 (2026-11-30)

- `design-review`: 設計書に「検討した案」の節があるときだけ、Agent 1 (構造) が、挙げた候補が同じ案の言い換えになっていないかと、採らなかった理由が比べた軸に沿っているかを見るようにした (#247)。その節が無い設計書や、見出しの違う箇所は見ない
- `tests/eval/`: 「検討した案」の節を持つケース `alternatives` (通知メール送信の非同期化) を、キー・偽指摘とともに足した (#247)。コアシードは、案A のパラメータだけを変えた案B (AL1) と、比較表と食い違う案C の不採用理由 (AL2) の2つ。`eval` の引数の説明と、`compare` の `direct` の対象 (100行未満のケース) にこのケースを足した。運用ルール6の `/aidd:eval` (deep、全5ケース、各1試行、12.30 USD) の結果は `tests/eval/results/2026-11-30.md`: コア検出率は既存4ケースで 13/13 (前回と同じ)、alternatives で 2/2。キー外指摘の分類 (手順4) は予算の上限のため行っていない

## 0.120.0 (2026-11-30)

- `autonomous-review`: 一時worktree・スナップショットの絶対パスを `state.json` から外し、実行IDディレクトリの `temp-assets.json` (`.gitignore` で無視し、資産をすべて消せたら消す) だけに書くようにした (#255)。`state.json` の版を 8 にし、`worktree` と `rounds[].snapshot` から `path` を削って `redaction` を足した。run の終わりに生の出力を `scripts/redact-local-paths.py` で伏せ、`--check` の結果を `redaction` に書く
- `.aidd/` のコミット方針を `docs/guides/project-setup.md` に明記した (#255)。実行の記録 (`.aidd/autonomous-review/`・`.aidd/issue-implement/`) はコミットせず、設定と人の判断 (`review-dismissed.md`・`learnings/` など) はコミットする。`/aidd:doctor` の項目13が、利用側の `.gitignore` が実行の記録を無視しているか・コミットするものを無視していないかを `git check-ignore` で確かめて案内する (`.gitignore` は書き換えない)
- design-doc・adr・test-perspectives・review-loop・design-sync・issue-split: 書く文章にローカルの絶対パスを書かず、リポジトリからの相対パスで書く規則を足した (#255)
- `scripts/check-local-paths.sh` を `templates/check-local-paths.sh` に移し、利用側の GitHub Actions の雛形 `templates/check-local-paths.yml.template` を足した (#255)。aidd 自身の CI も同じファイルを実行する (写しを持たず、配るものを毎回動かすため)。`templates/CLAUDE.md.template` に、絶対パスを書かない規則と `.aidd/` のコミット方針を足した
- `tests/consumer-path-leak-test.sh`: 利用側を模した使い捨てのリポジトリで、伏せた run の記録を `git add -A` してコミットしても絶対パスが履歴に入らないこと、伏せていない記録と絶対パス入りの aidd の文書がコミットの前に止まること、`<USER>`・`~` は止まらないこと、雛形の CI が当たることを確かめる (#255 の完了の条件)

## 0.119.0 (2026-11-30)

- `tool-reminder.sh`: git add / git commit を実行するディレクトリ (`git -C` の値か `cd` の先) に変数・コマンド置換・`~名前`・ワイルドカード・ブレース展開があるとき、および git add / git commit / git am に渡したパスに変数・コマンド置換があるときは、原因を名指しした理由で拒否するようにした (#260)。理由は、パスを書き下すか、別のコマンドで先に `cd` してから変数を使わずに git commit することを案内する
- `tool-reminder.sh`: コミットを作るほかの経路を git commit と同じに検査するようにした (#254)。`sh -c`・`bash -c`・`eval` などに渡した文字列、git のエイリアス、`cherry-pick`・`revert`・`merge`・`rebase`・`am` の `--continue`、`git am <パッチ>`、`xargs` の後ろのコマンドを検査し、既存の拒否も文字列の中に効く。
  中身が見えないもの (標準入力からのパッチ・`xargs git add`・`--pathspec-from-file`・対話のステージなど) は原因を名指しして拒否し、列挙できない理由ごとに文言を分けた。`env -u <名前>` で後ろの git の検査が外れていた不具合も直した
- `tool-reminder.sh`: aidd が利用側のリポジトリに書く文書と記録 (`.aidd/`・`docs/design/`・`docs/adr/`・`docs/test-perspectives/`・`docs/requirements/`) がコミットに入るときは、本人のホームディレクトリに加えて、ローカルの一時ディレクトリと、だれのものでも macOS / Windows のホームの絶対パスがあれば拒否するようにした (#255 の 3)。伏せ字とほかの絶対パスは通す。理由にはファイル名と行番号だけを出す
- `tests/hook-contract-test.sh`: fixture の作業ディレクトリ名を一般名にした (#256)

## 0.118.0 (2026-11-30)

- `eval`: develop・branch・凍結の手順が、形に当たらない記録・欠けた試行・0件を黙って通していたのを、名前を出して止まるようにした (#251)。`# eval freeze:` に `<manual>` を、`# eval develop grade:` に `<trials>` を足し、凍結の前に確かめる `# eval branch check:` を足した。`tests/eval/develop/freeze.sha256` の `collect`・`grade` の行を作り直した

## 0.117.0 (2026-11-30)

- `eval`: 生出力の抽出 (`# eval extract:`・`# eval codex extract:`・`# eval branch tools:`・`# eval develop collect:`) が、書いたファイルを新しい `scripts/redact-local-paths.py` に通して、残ったローカルのパスとユーザー名を伏せるようにした (#254・#256)。凍結 (`# eval freeze:`) は `raw/` に伏せるべきものが残っていれば止まり、`<repo>` も受け取る。`tests/eval/develop/freeze.sha256` の `collect` の行を作り直した
- `scripts/redact-local-paths.py` を足した (標準ライブラリだけ)。`FILE...` の中のホームのパス・一時ディレクトリ・ユーザー名などをその場で伏せ (`~`・`[tmp]`・`~/[path]`・`<USER>` など)、`--check FILE...` は伏せるべきものかほかの利用者のホームの形が残っていれば、値を出さずに `ファイル:行` だけを表示して終了コード1で終わる。契約テストは新しい `tests/redact-local-paths-test.sh` (#254 の書き誤ったパスを含む) と `tests/command-contract-test.sh`
- `tests/eval/results/`: 2026-11-28 の develop と issue-implement-skipped-steps の meta のプラグイン一覧に残っていた社内プラグインのパスを `~/[path]` に伏せ、その行のハッシュに合わせて SHA256SUMS を作り直し、結果ファイルの SHA256SUMS の sha256 を作り直した後の値にして、その旨を書いた (#256)。`tests/hook-contract-test.sh` の fixture は別の PR で直す

## 0.115.0 (2026-11-30)

- `autonomous-review`: 同種・系列不明の独立レビューで適格にできる範囲を、`claude-opus-5-5` について「境界」「例外の扱い」から、改名・リファクタ・入力検証・リソースの扱いを加えた6種類に広げた (#238)。`evaluated_scope.change_kinds` に `rename`・`refactor`・`input_validation`・`resource_handling` を足し、変わったコードのファイルがすべて `.py`・`.ts`・`.tsx` であること (`.md`・`.json`・`.yaml` などの文書・設定・データは数えない) も `within` の条件にした。異種 (`codex exec`) の run の適格条件は変えていない。`state.json` は `schema_version` 7 のまま

## 0.114.0 (2026-11-29)

- `tool-reminder.sh`: git commit でコミットに入るファイルに、hook を実行しているユーザーの `$HOME` (と realpath) のパスか、それを Claude Code の一時ディレクトリ名の形 (`/` と `.` を `-` にしたもの) にした文字列があれば、git commit を拒否するようにした (#254・#255)。理由にはファイル名と行番号だけを出す。`$HOME` が `/` か1階層のときは検査しない。リポジトリやインデックスを別に指定した・ファイルを列挙できない・検査が落ちた・20秒で終わらないときは通さない

## 0.113.0 (2026-11-29)

- `eval impl`: 同種の独立レビューで適格にできる範囲を測り直すため、評価の版 2 の手順と採点基準を足した (#238)。測るモデルは新しい `tests/eval/impl/methods.md` だけが持ち (凍結の対象)、同種は行ごとに `--model` を付けて起動し、試行名は `<case>-<記録名>-t<N>` にした。parse はモデル不一致の試行を失敗に数え、新しい `# eval impl spend:` は承認した上限の9割で止まる。`rubric.md` は版 2 にした。版 1 の結果とは比べない。設計: `docs/superpowers/specs/2026-11-29-eval-impl-v2-design.md`
- `tests/eval/impl/`: 版 2 のケースを14件足して19件にした (#238)。境界・例外の扱い・改名・リファクタ・入力検証・リソースの扱いの6種類が、どれも欠陥ありを2件 (Python と TypeScript を1件ずつ) と対照を1件持つ。キーに `言語:` と `不変条件の明示:` の行を足し、契約テストがこの形と種類ごとの件数を確かめる。版 1 の `freeze.sha256` を消して版 2 として凍結した

## 0.112.0 (2026-11-29)

- `autonomous-review`: `--reviewer claude` を、同じセッションの自己レビューから、新しい `claude -p` のプロセスによる独立レビューに変えた (#237)。ラウンドごとのスナップショットで Read・Grep・Glob だけに制限した `claude -p` を起動し、stream-json を検査して通れば本文を `reviewer-round<N>.txt` に書く。確かめられない run は `review_incomplete` で、自己レビューへのフォールバックは無い。適格になりうるのは `claude-opus-5-5` で「境界」「例外の扱い」だけの差分のときで、範囲の外は `human_judgment`。`/security-review` のブロックにも `--max-budget-usd 2` を足した

## 0.111.0 (2026-11-29)

- `design-doc`: issue-implement のレーン判定の「採否の判断が残る」に当たる変更では、「構成と責務」の前に「検討した案」の節を書くようにした (#235)。構造の違う候補を2つ以上挙げて比べ、採った案と採らなかった理由を書く。当たらない変更ではこの節を書かない。採った案がアーキテクチャ上の決定なら、保存後に `/aidd:adr` も提案する。`design-review` の観点は足していない

## 0.110.0 (2026-11-29)

- `issue-implement`: 7 の「変更の性質が求める検証」に起動確認を足した (#236)。差分が画面・ルート・エントリポイント・依存の組み立てを足す・変えるときだけ、アプリを起動して変更箇所を1回動かし、実施 (コマンドと結果)・不要と判断した理由・未実施 (理由) のどれかを表の後に書く。記録だけを求め、6 の完了条件と `outcome.json` の `completion` には含めない (`scripts/issue-outcome.py` とスキーマは変えていない)

## 0.109.0 (2026-11-29)

- `doctor`: `--assurance <qualification.json>` を足した (#161)。明示選択の保証構成について、主張ごとの `適合`・`不適合`・`未確認`・`対象外` と構成全体の状態を報告する。判定は新しい `examples/assurance/qualification/qualify.py` が行い、doctor は適合を判定しない。fixture の証拠は `未確認` (`fixture-only`) と報告する。`--assurance` を付けない doctor は何も変わらない。判定の規則と限界は `docs/assurance/adoption.md`。実際の VM・CI・GitHub での実測 (#230) は行っていない

## 0.108.0 (2026-11-28)

- `skill-gate.sh`: Codex で、モデルが `autonomous-review` の SKILL.md をシェルで読むコマンドを拒否するようにした (#225)。`hooks.json` の PreToolUse `Bash` エントリの `tool-reminder.sh` の後ろに足し、コマンドの語がこの plugin の `skills/autonomous-review/SKILL.md` そのものを指せば `deny` にする (Claude Code でも同じ)。記録の種類に `deny_shell_read` を足した。`--plugin-dir` で aidd のリポジトリを読み込んだ開発中は、そのリポジトリの SKILL.md を指す語を含む Bash も拒否される
- **Codex では更新後に `/hooks` で信頼し直しが要る**: PreToolUse `Bash` エントリに hook を1つ足した。このエントリの hook (`tool-reminder.sh` と `skill-gate.sh`) がどちらも信頼済みで有効かを `/hooks` で確かめ、未信頼なら信頼し直す。0.53.0 で `^Skill$` エントリに hook を足したときは既存の `usage-log.sh` の記録も止まったので、今回も既存の `tool-reminder.sh` の信頼が外れ、`git add -A` などの拒否が黙って止まる可能性がある (確かめていない)。信頼しないと、この拒否も働かない

## 0.107.0 (2026-11-28)

- `issue-implement`: テスト観点 (`aidd:test-perspectives`) とコードレビュー (`superpowers:requesting-code-review` か `/aidd:autonomous-review`) を省いた実行が `done` にならないようにした (#222)。この2つはレーンや表示された予算に関わらず省かず、実行できなければ `blocked/required_check_not_run` で止める。`outcome.json` を `schema_version` 3 にし、`done` の `completion` に `test_perspectives` と `code_review` (どちらも `ran` だけ) を足し、`artifacts.test_perspectives` の無い `done` を拒否する

## 0.106.0 (2026-11-28)

- `issue-implement`: 認可・信頼境界の変更で必要な `/security-review` が実行されないまま `done` を書けないようにした (#223)。`outcome.json` を `schema_version` 2 にし、`done` の `completion` に `security_review` (`ran` か `not_required`) を必須にした (それ以外は `scripts/issue-outcome.py` が拒否する)。実行が終わらなかったときは新しい reason `required_check_not_run` で `blocked` にする。設計: `docs/superpowers/specs/2026-11-28-issue-implement-outcome-design.md`
## 0.105.0 (2026-11-28)

- `retro`: 手順4-2の還流 issue の一覧取得から `--search 'reflux in:title'` を外し、`--label reflux-triaged --state open --limit 201` だけにした (#140)。ラベルを付けた直後に、対象があるのに「0件」と伝えていたのを直した

## 0.104.0 (2026-11-28)

- `tool-reminder.sh`: PreToolUse で拒否したコマンドが複数の操作をつないでいるとき、拒否の理由の最後に「拒否したので、このコマンドはつないだ他の操作も含めて何も実行されていない」の1行を足すようにした (還流 #219)。単独のコマンドの拒否には足さず、拒否の条件・`permissionDecision`・拒否の無いときの出力は変えない。設計: `docs/superpowers/specs/2026-11-28-deny-whole-command-note-design.md`

## 0.103.0 (2026-11-28)

- `eval`: `/aidd:eval develop` を足した (#133)。使い捨てのリポジトリと架空の issue のケース2つ (直行レーン・設計レーン) を `tests/eval/develop/` に置き、`claude -p "/aidd:issue-implement 1"` で非対話に動かして、受け入れテスト・既存テスト・実際に呼ばれた Skill と agent・outcome.json・GitHub への書き込みが無いことで採点する。必要な工程を省いた試行は不合格。ケースなどは `freeze.sha256` で実行前に凍結する
- `eval develop` の初回の結果を `tests/eval/results/2026-11-28-develop.md` に保存した (#133、各ケース2試行・参考値)。合格は4試行のうち1。準備で `CLAUDE_ENV_FILE` の `env.sh` を書いてスタブの `gh` を先頭にし、GitHub の認証情報を外すようにした。採点で、受け入れテストの import の失敗を既存テストに数えていたのを直した

## 0.102.0 (2026-11-28)

- `eval`: `/aidd:eval branch` を足した (#132)。design-review の条件付きの agent (Agent 4 プロジェクト固有観点・Agent 5 source-verifier・Agent 6 security-reviewer) の起動条件を測る未見ケース3つを、変種4つ (観点ファイルの有無、`--verify-sources` の有無) で `tests/eval/branch/` に置いた。起動は stream-json の実際の dispatch で判定し、正解キーは `freeze.sha256` をコミットしてから実行する。数字は手順3の検出率に足さない。運用ルール6の対象のプロンプトは変えていない
- `eval branch` の初回の結果を `tests/eval/results/2026-11-28-branch.md` に保存した (#132、各変種2試行・参考値)。Agent 4・5・6 の起動は8試行すべてで期待どおり (機微情報の保存だけで Agent 6 が起動 2/2、非機微な内部処理で起動しない 6/6)。Agent 4 のシードは観点つきで 4/4、観点なしで 0/4。source-verifier は3つの主張を2試行とも正しく判定し、到達できない参照を確認済みにしなかった。費用は合計 8.39 USD。初版の記録のブロックがバックグラウンドの agent の返答を取れなかったので直した

## 0.101.0 (2026-11-28)

- `autonomous-review`: Codex の read-only サンドボックスが起動しないままの `codex exec` の出力をレビュー成立と数えないようにした (#217)。ラウンドごとに `codex exec` の前に、モデルを呼ばない事前確認 (新しい節「サンドボックスの事前確認」) で `codex sandbox -P :read-only` の読み取りが通り書き込みが失敗することを確かめ、通らない・`-P` の無い版では `codex exec` を起動せず `human_required` (`review_incomplete`) にする。既定の挙動は変えていない

## 0.100.0 (2026-11-28)

- `autonomous-review`: `auto_merge_eligible` の条件を「異種AIレビュー完了」から「独立レビューの成立」に改めた (#134)。新しい文脈・対象 SHA の固定・過去の判定を渡さない・読み取り専用のスナップショットの4つがすべてのラウンドで確かめられれば同種モデルでも適格にできるが、`model_relation` が `same` / `unknown` なら評価した範囲に限る。満たさない run は `human_required`。`state.json` を `schema_version` 6 にし、`review_independence` を足した。設計: `docs/superpowers/specs/2026-11-28-autonomous-review-independence-design.md`

## 0.100.0 より前 (要約)

0.99.0 以前は版ごとに1行に畳んだ。この節と、0.100.0 以降で縮めた項目の全文は `git show bb5f030:CHANGELOG.md` で読める。

- 0.99.0 (2026-11-28): `usage-log.sh` がモデルの Skill 起動回数を `usage.json` の `model_counts` に分けて記録し、`retro` がモデルの起動と利用者の起動を分けて示すようにした。起動しすぎの測定結果も保存した (#204)
- 0.98.0 (2026-11-28): 保証条件と責任分担を `docs/assurance/contract.md` に定義し、主張ごとの記録用に `templates/assurance-claims.md.template` を足した (利用プロジェクトの `.aidd/assurance-claims.md` にコピーして使う) (#149)
- 0.97.1 (2026-11-28): `tool-reminder.sh`: `git add <文書> && git commit` を1回で実行したときに、test-perspectives の通知を出さないようにした (#197)
- 0.97.0 (2026-11-28): `tool-reminder.sh`: `gh pr`/`gh issue` の create・edit で、渡されたタイトルと本文がすべて日本語なら「日本語で書くこと」の通知を出さないようにした (#198)
- 0.96.0 (2026-11-28): `design-review` の小規模対象ショートカットでも条件に当たれば Agent 6 を dispatch し、Agent 2 に外部呼び出しの部分失敗の観点を足し、`eval` の `direct` の説明をそろえた。評価結果も保存した (#200, #201)
- 0.95.0 (2026-11-28): `test-perspectives`・`design-doc`・`design-review` をモデルから起動できるようにし、description を「いつ使い、いつ使わないか」の形に書き直した。`tests/command-contract-test.sh` で許可リスト外の skill の制限を確かめるようにした (#196)
- 0.94.0 (2026-11-28): `issue-implement` が止まるたびに終了状態を `.aidd/issue-implement/<実行ID>/outcome.json` に残すようにし、`scripts/issue-outcome.py` と `tests/issue-outcome-test.sh` を足した。止まる前に `python3` を実行するので、権限設定によっては確認が増える (#191)
- 0.93.0 (2026-11-27): `eval`: design-review の構成比較 (`/aidd:eval compare`) の手順を足した (#130)
- 0.92.0 (2026-11-25): `eval`: 実装レビューの同種・異種比較 (`/aidd:eval impl`) の資産と手順を足し、初回の結果を保存した (#131)
- 0.91.0 (2026-11-25): hooks: `write-guard.sh`・`tool-reminder.sh`・`skill-gate.sh`・`harness-adapter.sh` の python を UTF-8 mode (`-X utf8`) で起動するようにした (#184)
- 0.90.0 (2026-11-25): `autonomous-review`: 本文を出す `git diff` に `--no-textconv` を付け、Codex に渡すスナップショットを `git archive` ではなく生の blob から作るようにした (#177)
- 0.89.0 (2026-11-24): `autonomous-review`: 実装監査 `/security-review` を判定者のセッションではなく使い捨ての clone 上の新しい `claude -p` で最後に1回だけ実行し、起動した run は `human_required` で終えて利用者に `.git` の設定・hooks・作業ツリーを確かめるよう伝えるようにした。`issue-implement` も起動後はコマンドを動かさず止まる (#171)
- 0.88.0 (2026-11-24): `write-guard.sh`・`tool-reminder.sh`: 入力に孤立サロゲートがあると計算済みの拒否が出力で失われていたのを直した (#181)
- 0.87.0 (2026-11-24): `issue-implement` の完了報告と `autonomous-review` の `report.md` の対応表を7列にし、原要件から追えるようにした (#124)
- 0.86.0 (2026-11-24): `autonomous-review`: `-diff` やバイナリ扱いで本文が出ないファイルをレビュー済みに数えていたのを直し、未レビューとして `human_required` にするようにした (#170)
- 0.84.0 (2026-11-24): Cursor の skill gate の残課題を直し、相対パス・`~`・root の無い Read を照合し、孤立サロゲートを含む `file_path` でも gate を呼ぶようにした (#173)
- 0.83.0 (2026-11-24): `tool-reminder.sh`: `git commit` 時の test-perspectives の催促を、実装前に観点を出す方針に合わせた (#166)
- 0.82.0 (2026-11-24): `autonomous-review`: 中断した run を検出して新しい実行IDでやり直す手順を定め、一時資産の後片付けをこの run が作ったと確かめられたものに限った (#125)
- 0.81.0 (2026-11-24): `doctor`: `--hooks` を足し、hook の実動作とハーネスごとの保護範囲を確かめられるようにした (#123)
- 0.80.0 (2026-11-24): `gh pr create` 前のレビュー証跡の確認が古い・未完了の `state.json` でも警告を消していたのを直し、`autonomous-review` の `state.json` を `schema_version` 5 にした。v4 以前の証跡は警告されるので再実行が必要 (#122)
- 0.79.0 (2026-11-24): `asset-audit`: 結論を基準ごとに「問題なし」「判定不能」「改善候補あり」に分けた (#128)
- 0.78.0 (2026-11-24): `eval`: レビューの実行をケース・試行ごとに新しい実行担当セッション (`claude -p`) に分け、生出力の凍結と照合の後に keys と過去結果を読むようにした (#129)
- 0.77.0 (2026-11-24): Cursor の `skill-gate` が、入力の表記ではなく実ファイルの同一性で `autonomous-review` の SKILL.md の Read を判定するようにした (#120)
- 0.76.0 (2026-11-24): `autonomous-review` のセキュリティ観点で、実装差分の監査を `aidd:security-reviewer` から Claude Code 組み込みの `/security-review` に移し、実行できなければ `human_required` にした。`issue-implement` も合わせた (#121)
- 0.75.0 (2026-11-23): `templates/CLAUDE.md.template` の「AI運用」節を issue-implement のレーン判定と実装前の観点出しに合わせて書き直し、`session-start.sh` のナッジも改めた (#127)
- 0.74.0 (2026-11-23): `harness-adapter.sh` が子の非0終了とシグナル終了を区別して記録し、異常終了時は有効な拒否 JSON だけを保持するようにした (#119)
- 0.73.0 (2026-11-23): `scripts/learnings.py add` が同じ session・同じ `signature` の観測があれば書かずに終了コード5で終えるようにし、`incident-retro`・`autonomous-review` で5を「記録済み」として扱うようにした (#144)
- 0.72.0 (2026-11-23): `asset-audit` で auto memory の索引の判定に使う正規表現 `LINK` が、一重引用符と丸括弧のタイトルを付けたリンクの memory を `unindexed` として改訂の候補に出していたのを直した (#145)
- 0.71.0 (2026-11-23): `autonomous-review` のセキュリティ観点・`issue-implement` §5 の `/security-review`・`test-perspectives` のセキュリティ分類の発動条件に、機微情報をファイル・ログ・キャッシュに保存する場合を足した (#110)
- 0.70.0 (2026-11-23): `tool-reminder.sh` で共有状態の破損や記録失敗により計算済みの危険操作の拒否JSONが失われる問題を修正し、状態の検証と非ブロッキングのロックを入れた (#118)
- 0.69.0 (2026-11-23): `incident-retro` に aidd 本体への還流の issue 草案の作成 (既定で無効、clone ごとに `git config aidd.reflux true` で有効) を、`scripts/learnings.py` に `scan` を、`retro` に保守者がラベル `reflux-triaged` を付けた `[reflux]` issue の集計と反映の手順を足した (#107)
- 0.68.0 (2026-11-23): `autonomous-review` が、知見の台帳を有効にしたリポジトリで confirmed と deferred の指摘の型を `source: autonomous-review` の観測として台帳に書き、昇格候補を示すようにし、`scripts/learnings.py` に review の型の規則を足した。`state.json` の `schema_version` を `4` にした (#108)
- 0.67.0 (2026-11-23): `asset-audit` が auto memory を棚卸しの対象に加え、索引に無い memory・正典との重複・台帳で昇格済みの memory を判定するようにした (#106)
- 0.66.0 (2026-11-23): `incident-retro` が、知見の台帳が有効なとき auto memory の feedback を読んで台帳の観測の候補にするようにし、`tests/incident-retro-memory-test.sh` を足した (#105)
- 0.65.0 (2026-11-22): 利用側リポジトリに知見の台帳 (`.aidd/learnings/`) と `scripts/learnings.py` を足し、`incident-retro` での照合と `tool-reminder.sh` でのコミット時の検査を足した。既定で無効で、clone ごとに `git config aidd.learnings true` で有効にし、有効にする前に台帳の全ファイルに `learnings.py check` をかける CI の手順を入れる (#104)
- 0.64.0 (2026-11-22): `sandbox-settings.json.template` で `gh` を sandbox の中に戻し、`env` に `SSL_CERT_FILE`・`GH_CONFIG_DIR`・`PIP_USE_DEPRECATED` を足して不要になった `gh` の deny を外し、`doctor` の項目9を合わせた。`SSL_CERT_FILE` には Go 1.27 以上でビルドした `gh` が要り、起動後に `gh auth status` で確かめる。Linux では `SSL_CERT_FILE` を外す (#115)
- 0.63.0 (2026-11-22): `doctor` に項目9「利用側の sandbox 設定」を足し、`sandbox.enabled` が true でないときや、`excludedCommands` に `gh` があるのに `GH_TOKEN`・`GITHUB_TOKEN` が無いときに WARN するようにした (#96)
- 0.62.0 (2026-11-22): `tool-reminder.sh` が既定ブランチ (push 先のリモートの `HEAD` と `main`/`master`) への force push とリモート削除を拒否するようにし、`sandbox-settings.json.template` に破壊的操作の確認と危険な `gh` のサブコマンド・認証情報の deny を足した。README に GitHub の ruleset を有効にする手順を足した (#97, #98)
- 0.61.0 (2026-11-22): `design-review` の Agent 2 のデータフローの観点に並行性を足し (`design-doc` のデータフローの節にも同時に読み書きされる状態の対策を書かせる)、Agent 6 の起動条件に機微情報をファイル・ログ・キャッシュに保存する設計を足した (#3)
- 0.60.0 (2026-11-22): `issue-implement` の §5 に、守りの処理を足す・直す・共通化する差分で `aidd:reviewer` に同じ形の箇所を見させる「横展開のレビュー」を足し、`tests/command-contract-test.sh` が `test-perspectives` の文言も検査するようにした
- 0.59.0 (2026-11-22): `issue-implement` に「同じ形の箇所に広げる」(4-5) と「テストや項目を消すとき」(4-6) を足し、`test-perspectives` に異常系・回帰・認可の観点を、`autonomous-review` に横展開観点 (`state.json` の `sibling_coverage`、`schema_version` を `3`) を足した
- 0.58.0 (2026-11-22): `design-review` の Agent 2 でデータモデルの根拠を求める範囲をスキーマを緩める選択に絞り、Agent 1 でコンポーネントのコード上の配置の記載を見るようにした (#93, #95)
- 0.57.0 (2026-11-22): `design-doc` の「構成と責務」にコンポーネントごとのコード上の配置を書かせ、`issue-implement` の完了条件に差分の各ファイルを設計書の配置と照らす「配置」を足した (#86)
- 0.56.0 (2026-11-21): `design-doc` / `design-review` が、永続化を含む設計でスキーマを緩める選択の理由、検索条件とインデックスの前提、一度に読む件数の上限を扱うようにした (#85)
- 0.55.0 (2026-11-21): `templates/sandbox-settings.json.template` を足し、README に「ローカルで権限を絞って使う」(Bash の sandbox、通信先と認証情報の読み取りの制限、`gh` に対象リポジトリだけの fine-grained PAT を `GH_TOKEN` で渡す手順、HTTPS の `git push` 用の credential helper の置き方) を書いた (#84)
- 0.54.0 (2026-11-21): `issue-implement` の完了報告と `autonomous-review` の `report.md` に、観点とテストの対応表を書かせるようにした (#87)
- 0.53.3 (2026-11-18): `/aidd:eval` に、複数の節を照らし合わせないと見つからないシードを持つ `crosscut` ケースを足した (#76)
- 0.53.2 (2026-11-18): `issue-implement` が設計レーンの規模超過で提案する `/aidd:issue-split` に、設計書のパスとこの issue の番号を渡すようにした
- 0.53.1 (2026-11-17): `skill-gate.sh` の Cursor の Read の拒否をファイルの同一性で判定し、python が判定できないときは Read なら `deny` を返し、件数の記録でロックを待たないようにした
- 0.53.0 (2026-11-17): `autonomous-review` をモデルからも起動できるようにし、起動前に `ask` で許可を取る `hooks/scripts/skill-gate.sh` を足した (Cursor では SKILL.md の `Read` を拒否する)。Codex は `hooks.json` の `^Skill$` エントリが変わったので `/hooks` で信頼し直すこと
- 0.52.0 (2026-11-07): `/aidd:eval` の手順4でキー外の指摘を判定エージェント2体に分類させ、総トークン・最終報告の指摘件数・ノイズ率を指標に加えた (#74)
- 0.51.0 (2026-11-06): `/aidd:eval` に偽指摘 (`tests/eval/planted/`) を混ぜ、refuter が誤った指摘を落とせるかを測るようにした
- 0.50.1 (2026-10-28): `tool-reminder.sh` と `usage-log.sh` を `python3 -I -c` で起動し、利用側の `json.py` などが実行されないようにした (#43)
- 0.50.0 (2026-10-28): `adr` / `design-doc` / `design-sync` / `doctor` / `infra-audit` / `issue-implement` / `test-perspectives` を `skills/<name>/SKILL.md` に移し、空になった `commands/` を消した (#61)
- 0.49.0 (2026-10-28): `issue-split` / `issue-select` / `retro` / `asset-audit` / `incident-retro` を `skills/<name>/SKILL.md` に移し、`commands/` から消した (#60)
- 0.48.0 (2026-10-28): `autonomous-review` を `skills/autonomous-review/SKILL.md` に移し、`commands/` から消した (#59)
- 0.47.0 (2026-10-28): `design-review` と `eval` を `skills/<name>/SKILL.md` に移し、`commands/` から消した (#58)
- 0.46.0 (2026-10-28): `.codex-plugin` と `.cursor-plugin` に `"skills": "./skills/"` を載せ、既存の自動 skill が Codex / Cursor に届くようにした (#57)
- 0.45.0 (2026-10-28): `agents/*.md` から生成する Codex 用の custom agent TOML を `.codex/agents/` に置き、`~/.codex/agents/` へコピーする `scripts/install-codex-agents.sh` を足した (Codex のプラグイン導入では TOML が届かないため、これで導入する)
- 0.44.0 (2026-10-27): Cursor の Write にも `write-guard.sh` を配線し、python3 が無いときは `adapter-skips.json` に `no_python3` を書くようにした
- 0.43.0 (2026-10-27): Codex と Cursor でも git/gh の deny と Codex の新規ファイル deny を効かせる `harness-adapter.sh` と `hooks/hooks-cursor.json` を足した。Codex では `/hooks` での信頼が必要で、`hooks.json` のエントリが変わるリリースでは信頼し直す
- 0.42.0 (2026-10-03): `issue-split.md` で、重複の判断、失敗した操作を再試行しないこと、未登録の依存の扱い、実行環境がコマンドを拒否したら残りの書き込みを止めることなど、判断が揺れていた5点を決めた (#48)
- 0.41.2 (2026-10-03): `issue-split.md` の重複検索に `--json number,title,state` と `--jq` を付けて件数で上限を判定し、検索結果の区分を上から順に当てはめるようにした
- 0.41.1 (2026-10-03): `issue-select.md`・`issue-split.md` の `gh api` 失敗時の理由を事実に合わせ、`issue-split.md` で重複検索に `--limit 100` を付けて未作成の単位と未登録の依存の扱いをまとめて決めた
- 0.41.0 (2026-10-02): `issue-split.md` が作成した issue を元の issue のサブ issue に、依存を blocked by に登録するようにし、`issue-select.md` が open の子を持つ親と blocked by された issue を候補から外すようにした
- 0.40.0 (2026-09-30): `write-guard.sh` の資産重複の案内に、`AIDD_ASSET_OVERLAP_PLUGINS` で指定した他のプラグインの資産を加え、解析を `scripts/asset_index.py` に切り出した (#34)
- 0.39.0 (2026-09-30): issue 1本を着手ゲートから完了条件まで進める `issue-implement.md` と、open issue から今着手できる分を選ぶ `issue-select.md` を追加した (#24)
- 0.38.0 (2026-09-30): 複数の issue・タスクを worker に並行実装させるコーディネーターの規律 `skills/parallel-coordinator/` を追加した (#25)
- 0.37.0 (2026-09-30): 利用側の資産を棚卸しする `asset-audit.md`、事故の再発防止の置き場を決める `incident-retro.md`、hook の発火を記録する `templates/aidd-hook-log.sh` を追加し、`session-start.sh` が棚卸しの期限切れで促すようにした (`AIDD_DISABLE_HOOK_LOG=1`・`AIDD_DISABLE_AUDIT_NUDGE=1` で無効化) (#26)
- 0.36.0 (2026-09-30): `write-guard.sh` が利用側で `.claude/` に新しい資産を作るとき aidd の資産一覧を渡して同名なら拒否するようにし、`hooks/asset-index.json`・`scripts/generate-asset-index.py`・`asset-overlap-prompt-hook.json.template` を追加した (#28)
- 0.35.0 (2026-09-30): サンドボックスの読み取り拒否によく入る名前の新規ファイルを拒否する `write-guard.sh` を追加した (`AIDD_UNREADABLE_NAME_PATTERNS` で差し替え、`AIDD_DISABLE_UNREADABLE_NAME_GUARD=1` で停止) (#21)
- 0.34.0 (2026-09-30): コメント・テスト名・コミット本文に4分類を当てる `four-kinds-check` skill を追加し、`tool-reminder.sh` が `git commit` の後に HEAD の本文と件名の形式を検査するようにした (#20)
- 0.33.0 (2026-09-30): 優先度ラベルを判定・付与する `issue-priority` skill を追加し、`tool-reminder.sh` が `AIDD_REQUIRED_LABEL_PREFIX` 設定時にその接頭辞のラベルが無い `gh issue create` を拒否するようにした (#27)
- 0.32.0 (2026-09-30): `tool-reminder.sh` に、未コミットの作業を失う git 操作と指名しないステージの拒否、主ツリーを別セッションが使用中のときの worktree 移動の促し、直近の `gh issue list --search` が無い `gh issue create` の拒否を足し、`/aidd:issue-split` に起票前の重複検索を足した (#21)
- 0.31.0 (2026-09-30): `tool-reminder.sh` が `gh pr create` の前に `.aidd/autonomous-review/` の証跡が無ければ警告するようにし、判定を集めて JSON 1つで出す dispatcher に改め、コマンドを shlex で分割して判定するようにした (#19)
- 0.30.0 (2026-09-30): `model-selection` skill に実際に渡した `model` 引数を確かめる手順とモデルの決まる順序を、`review-loop` skill にサブエージェントの「全件確認した」を確かめる手順を追加した (#23)
- 0.29.1 (2026-09-30): `autonomous-review.md` で、codex の成否を最終メッセージの JSON パースで判定し、`< /dev/null` と timeout で起動し、`.aidd/` を除いたスナップショットで実行するようにして、異種レビューを失ったまま進む経路を塞いだ (#22)
- 0.29.0 (2026-09-09): `CLAUDE.md.template` に、コメントには Why not だけを書くコメントの置き場所の規約と違反例を同梱した (#6)
- 0.28.0 (2026-09-09): `session-start.sh` の不明点の確認指示を、`AskUserQuestion` を名指ししない経路非依存の文言にし、README に非対話・監督下のセッションでの扱いと `AIDD_DISABLE_CLARIFY_NUDGE=1` の使いどころを追記した (#8)
- 0.27.1 (2026-09-09): `adr.md` に、ローカル全ブランチ・`origin/HEAD`・未マージのリモートブランチから既存番号を集めて最大 +1 を使う採番手順を追加した (#12)
- 0.27.0 (2026-09-09): `autonomous-review.md` で `state.json` のキーを表として固定して `schema_version` を導入し、`deferred` の追跡先の確定をループの終了条件に加えた (#11, #10)
- 0.26.0 (2026-09-09): `autonomous-review.md` に差分の性質に応じたエラーハンドリング・セキュリティ観点のレビューを条件付きで追加し、`usage-log.sh` の記録経路を `/aidd:<name>` プロンプトと Skill ツールの2つに定め、旧版の `prompt_log` を削除するようにした (#9, #7)
- 0.25.6 (2026-08-22): `autonomous-review.md` で `--base` / `--head` / `--reviewer` が未指定でも AskUserQuestion で決めてからレビューを始めるようにした
- 0.25.5 (2026-08-03): `autonomous-review.md` に、同一モデル自己レビューを選べる `--reviewer claude` を追加した (最終判定は常に `human_required`)
- 0.25.4 (2026-08-03): `autonomous-review.md` / `design-review.md` の `argument-hint` をクォートし、フロントマター YAML のパースエラーを修正した
- 0.25.3 (2026-08-01): 利用側プロジェクトの静的解析・重複/未使用コード検出・多OS CI の導入状況を診断する `infra-audit.md` を追加した
- 0.25.2 (2026-08-01): `autonomous-review.md` に、任意の2ブランチ間の三点差分を一時 worktree でレビューする `--base <branch> --head <branch>` を追加した
- 0.25.1 (2026-08-01): Codex の異種AIレビュー・`aidd:refuter` による現物検証・品質ゲート・自動マージ可否判定をローカルで統合する `autonomous-review.md` と、その契約テスト `tests/autonomous-review-contract-test.sh` を追加した
- 0.25.0 (2026-07-18): `parallel-investigation` skill を削除し、`review-loop` を縮小し、prompt history と20セッション nudge を削除し、`design-perspectives` の OWASP 観点を Agent 6 に一本化した
- 0.24.0 (2026-07-18): `design-review.md` に `--depth=standard|deep` を追加し、3本の Bash hook を `tool-reminder.sh` に統合し、全プロンプト履歴の保存を `AIDD_PROMPT_LOG=1` の opt-in にした
- 0.23.0 (2026-07-18): hook の照合対象を `tool_input.command` に限って誤発火を直し、`clarify-nudge.sh` を廃止して `session-start.sh` に統合し、`design-review.md` で high/mid が無い場合に arbiter を起動しないショートカットを追加した
- 0.22.0 (2026-07-18): design-review の精度を測る `/aidd:eval` と、シード欠陥入りのケース・正解キーを追加し、README に運用ルール6を足した
- 0.21.0 (2026-07-17): `test-perspectives.md` に条件付きの分類「セキュリティ」を追加し、負荷・性能テストをスコープ外と明記した
- 0.20.0 (2026-07-17): `templates/design-perspectives.md.template` と STRIDE の `agents/security-reviewer.md` を追加し、`design-review.md` で Agent 6 として条件起動するようにし、`agents/refuter.md` にセキュリティ指摘の反証規則を追加した
- 0.19.0 (2026-07-17): `session-start.sh` の20セッションごとの retro nudge に `usage.json` の集計サマリを注入し、その決定を `docs/adr/0001-retro-nudge-summary-injection.md` に記録した
- 0.18.0 (2026-07-17): 承認して棄却した指摘を `.aidd/review-dismissed.md` に保存し、`design-review.md` が開始時にそれを読み込んで再報告しないようにした
- 0.17.1 (2026-07-17): `design-review.md` に、`/security-review` への委譲ポインタ、ログ・メトリクス設計の運用観点、`.aidd/design-perspectives.md` への追加案内を足した
- 0.17.0 (2026-07-17): stdd と連携し、`test-perspectives.md` の境界値の観点に BVA/ECP 適用の印を付け、ケース導出を `/stdd:test-design` に委ねた
- 0.16.0 (2026-07-14): 設計を PR 単位に分けて issue を作る `commands/issue-split.md` を追加し、`design-doc.md` が規模の大きい設計で `/aidd:issue-split` を勧めるようにした
- 0.15.0 (2026-07-14): 反証役の `agents/refuter.md` を追加して `design-review.md` に反証段を挟み、`review-loop` に棄却済み指摘の持ち越し・深刻度ルーブリック・静的検査の先行実行を足した
- 0.14.0 (2026-07-13): 終了条件と深刻度の語彙を定める `skills/review-loop/` を追加し、`test-perspectives.md` に分類「フレームワーク結合」を追加した
- 0.13.0 (2026-07-12): marketplace を `aidd-local` から `aidd` に改名し (既存の導入は `/plugin marketplace add chun-mura/aidd` の後に `/plugin install aidd@aidd` で入れ直す)、LICENSE・hook の opt-out・`templates/team-settings.json.template`・CI を追加した
- 0.12.0 (2026-07-10): `design-review.md` で、reviewer に全文読了と読了状況の報告を求め、大きな対象を複数 agent に分け、arbiter が読み切れていない指摘を除くようにした
- 0.11.0 (2026-07-09): `git push` の後に PR のタイトル・本文の更新を促す `hooks/scripts/pr-sync-reminder.sh` を追加した
- 0.10.0 (2026-07-09): `gh pr/issue create|edit` の前に日本語で書くよう促す `hooks/scripts/gh-language-reminder.sh` を追加した
- 0.9.0 (2026-07-09): 設計書の外部で確かめられる主張を検証する `agents/source-verifier.md` を追加し、`design-review.md` の `--verify-sources` で Agent 5 として起動するようにした
- 0.8.0 (2026-07-09): `skills/adr-recall/`・`hooks/scripts/usage-log.sh`・`commands/design-sync.md`・`commands/doctor.md` を追加し、`test-perspectives.md` の出力保存と `.aidd/design-perspectives.md` による Agent 4 に対応した
- 0.7.0 (2026-07-08): session-start hook が superpowers を検出できないとき警告するようにし、README に必須の併用プラグインとして記した
- 0.6.0 (2026-07-08): `commands/retro.md` を追加し、session-start hook が20セッションごとに `/aidd:retro` を促すようにした
- 0.5.0 (2026-07-08): AskUserQuestion での確認を促す UserPromptSubmit hook (clarify-nudge) を追加し、design-doc / adr が書く前に曖昧な点を確認するようにした
- 0.4.0 (2026-07-08): `commands/design-doc.md` と `commands/adr.md` を追加し、superpowers-usage.md に資産形態の指針を足した
- 0.3.0 (2026-07-08): design-review の統合・裁定を常に opus で行う `agents/design-arbiter.md` を追加した
- 0.2.0 (2026-07-08): 受け身の文書を `skills/model-selection/`・`skills/parallel-investigation/` の skill に変え、SessionStart と `git commit` の hook を足し、`design-review` が reviewer 3体を並列起動するようにした
- 0.1.0 (2026-07-08): 初版 (design-review・test-perspectives のコマンド、scout・reviewer の agent、テンプレート、tips)
