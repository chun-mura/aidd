---
status: draft
---

# 利用側リポジトリに aidd が絶対パスを書かない・コミットさせない (#255 の 1・2・4)

規模: 複数の skill・テンプレート・テストにまたがるが、新しいコンポーネントは CI 用テンプレート1つとテスト1つ。要約形式で書く。

## 背景と目的

aidd の成果物が利用側リポジトリに一時ディレクトリやホームの絶対パスを書き、`git add -A` でそのまま公開リポジトリの履歴に入りうる (#255 の調査: `state.json` 29件中15件、reviewer の stderr 全件、`gate-*.txt`)。成果物に絶対パスを書かないこと、実行の記録をコミットしない方針を明示して `/aidd:doctor` で確かめること、利用側が CI で止める手段を配ることで防ぐ。

## スコープ / やらないこと

やる (#255 の 1・2・4 と完了の条件のテスト):

1. autonomous-review: 一時資産の絶対パスを `state.json` から外す。実行IDディレクトリの記録を、run の終わりに共通の伏せ字スクリプトで伏せる。`state.json` と `report.md` には初めから絶対パスを書かない
2. 文章を書く skill (design-doc・adr・test-perspectives・review-loop・design-sync・issue-split) に「絶対パスを書かず、リポジトリからの相対パスで書く」を足す。incident-retro の還流の草案は `learnings.py scan` が絶対パスを既に拒否するので足さない
3. `.aidd/` のコミット方針を明文化し、`/aidd:doctor` が利用側の `.gitignore` を確かめて案内する
4. 追跡しているファイルの絶対パスの形を検査するスクリプトと CI の雛形を `templates/` に置き、`templates/CLAUDE.md.template` に規則を足す
5. 利用側を模した使い捨てのリポジトリのテスト

やらない:

- コミット前の hook の検査範囲の拡大 (#255 の 3): worker A の PR (`hooks/scripts/tool-reminder.sh`) が持つ。本設計はそれを前提に使うだけ
- 伏せ字のスクリプト本体 (`scripts/redact-local-paths.py`): worker B の PR (#254 の 1) が作る。本設計はそのインターフェースだけに依存する
- 利用側の `.gitignore` の自動編集 (今の方針を保つ)
- 過去の run の記録の書き換え・移行 (後方互換は要らないと所有者が決めた)
- autonomous-review のレビュー・判定の手順そのものの変更
- 利用側にコピーした検査スクリプト・workflow の更新の配布 (コピーは利用側の資産。aidd の revert や修正は届かない。templates/README.md にそう書く)

## 検討した案 (一時資産のパスの置き場所)

片付けと、別の run の「開始時の確認」は、一時worktree・スナップショットの実パスを要る。候補:

| 案 | 後戻りの費用 | 複雑さ | 既存構造との整合 |
|---|---|---|---|
| A. 実行IDディレクトリに `temp-assets.json` を置き、同じディレクトリに `temp-assets.json` だけを無視する `.gitignore` を書く | 低い (ファイル名を変えるだけ) | 低い | 実行IDディレクトリに閉じる。開始時の確認は同じ場所を読む |
| B. `$(git rev-parse --git-common-dir)/aidd/...` に置く | 中 | 中 | worktree では共通の `.git` が作業ディレクトリの外にあり、sandbox で書けないことがある (aidd 自身の sandbox で `.git/worktrees` が読み取り専用になるのを観察済み) |
| C. `state.json` に `$TMPDIR` 相対の形で書く | 低い | 中 | `$TMPDIR` は sandbox の有効・無効で別のパスに解決される。同じセッションでも呼び出しごとに違いうるので、片付けが別のディレクトリを指しうる |
| D. `state.json` に実パスを書いたまま、run の終わりに伏せる | 低い | 低い | 伏せた後は中断した run の資産を辿れない (開始時の確認が使えない) |

**採るのは A。** B は書き込めない環境で run が `failed` になり、C は片付けの対象を取り違えうる (削除の誤り)。D は中断した run の資産の追跡という既存の要件 (#125) を壊す。A の `.gitignore` は aidd が作るファイルだけを無視し、利用側の `.gitignore` は変えないので、「`.gitignore` を自動では変えない」方針に反しない (pytest・mypy が自分のキャッシュに `.gitignore` を置くのと同じ型)。実行IDディレクトリ全体を無視する `.gitignore` は書かない。コミットするかは利用側が決めるもので、それを aidd が勝手に変えると利用者の予想と違うため (方針は 3 で明文化して doctor で案内する)。さらに、記録したすべての資産を削除できたら `temp-assets.json` を消し、完了した run には絶対パスを残さない。

## 構成と責務

| コンポーネント | 配置 | 責務 |
|---|---|---|
| 一時資産の記録 | `skills/autonomous-review/SKILL.md` (「中断と再実行」「後片付け」「state.json のスキーマ」) | 実パスを `temp-assets.json` に書き、`state.json` には `created` / `removed` だけを残す。全資産を削除できたら `temp-assets.json` を消す |
| run の終わりの伏せ字 | 同上 (「状態と証跡」) | 後片付けの後に、実行IDディレクトリ直下の通常ファイル (`temp-assets.json` と `.gitignore` を除く) を `scripts/redact-local-paths.py` で伏せ、`--check` で確かめ、結果を `state.json` の `redaction` に書く |
| 相対パスの規則 | 上の6つの skill の SKILL.md | 書く文章に絶対パスを書かない (同じ1文。contract test で揃いを確かめる) |
| コミット方針 | `docs/guides/project-setup.md` の「ディレクトリ規約」と「`.aidd/` のコミット方針」 | `.aidd/` の各パスがコミット対象かを書く (正本) |
| doctor の確認 | `skills/doctor/SKILL.md` 項目13 | 正本に従い、`git check-ignore` で実行の記録が無視されているか、コミットするものが無視されていないかを見て、WARN と `.gitignore` に足す行を案内する |
| 絶対パスの検査 | `templates/check-local-paths.sh` (`scripts/` から移す)、`templates/check-local-paths.yml.template` | 追跡しているファイルの形の検査 (1つの正本)。aidd 自身の CI も同じファイルを実行する |
| CLAUDE.md の規則 | `templates/CLAUDE.md.template` | 絶対パスを書かない規則と `.aidd/` のコミット方針 |
| 完了の条件のテスト | `tests/consumer-path-leak-test.sh` | 使い捨てのリポジトリで、記録の伏せ字・hook の拒否・雛形の CI を確かめる |

`scripts/check-local-paths.sh` は `templates/` に移して1つにする (`git mv`)。写しを2つ持つと形が分かれる (#255 の「同じ検査を利用側でも使えるように」)。`.claude/CLAUDE.md` は templates を「利用側にコピーするもの」としているが、この1ファイルは aidd 自身の CI でも実行する例外として、`.claude/CLAUDE.md` の Commands にそう書く (利用側に配るものを自分でも毎回動かすので、配ったものが壊れていれば aidd の CI で気づく)。

## インターフェース

- `temp-assets.json` (実行IDディレクトリ直下): `{ "worktree": string | null, "snapshots": { "<round>": string } }`。値は作成前に書く絶対パス
- 実行IDディレクトリの `.gitignore`: `temp-assets.json` と `temp-assets.json.tmp` の2行
- `state.json` `schema_version` 8: `worktree` は `{ "isolated", "created", "removed" }`、`rounds[].snapshot` は `{ "commit", "diff_applied", "created", "removed" }` (`path` を削る)。`redaction` を足す: `null` (伏せる前・中断) / `"clean"` (`--check` が0) / `"residual"` (伏せ残り・スクリプトが無い・失敗)
- 記録の文字列 (`reviewer_command`・`quality_gates[].command`・`report.md`): リポジトリの中はリポジトリからの相対パス (実行IDディレクトリも `.aidd/autonomous-review/<実行ID>`)、外は置き換え記号 `<snapshot>` (そのラウンドのスナップショット)・`<worktree>` (品質ゲート用の一時worktree)・`<home>` で書く。**記録用の表記で、実行には使わない**。実パスが要る操作 (片付け・開始時の確認) は `temp-assets.json` だけを読む
- 伏せ字: `python3 -I <redact-local-paths.py> FILE...` (その場で伏せる)、`--check FILE...` (残れば file:line を出して1で終わる)。worker B のインターフェースのまま
- `redaction.txt` (実行IDディレクトリ直下): 伏せたファイルごとに `<ファイル名>\t<伏せる前の sha256>\t<伏せた後の sha256>` の1行、最後に `check exit <N>`
- doctor 項目13: 下の「エラー処理」の通り
- 雛形の CI: 利用側が `templates/check-local-paths.sh` を `scripts/check-local-paths.sh` に、`templates/check-local-paths.yml.template` を `.github/workflows/check-local-paths.yml` にコピーする。workflow は `push` (main) と `pull_request` だけで動き、`permissions: contents: read`。`pull_request_target` は使わない (書き込みの token で PR のコードを動かさないため)

## データフロー

- 一時資産のパスの持ち主は `temp-assets.json` だけ (`state.json` との二重管理をなくす)。`state.json` の `created` / `removed` は状態、`temp-assets.json` は場所
- 書く順序 (実行IDディレクトリを作った直後): `.gitignore` → `git check-ignore -q --no-index` で `temp-assets.json` が無視されることを確かめる (git のリポジトリの中で) → `{"worktree": null, "snapshots": {}}` の `temp-assets.json`。どれかに失敗したら `temp-assets.json` を作らずに `failed`
- 資産ごと (作成前): `temp-assets.json` の全体を `temp-assets.json.tmp` に書いて `rename` で差し替える (途中で止まっても前の記録を失わない) → `state.json` に `created: false` → `mkdir` (`-p` なし) → `created: true`。今の「作成前に記録する」順序を、場所を変えて保つ
- 片付け: 自分の run の `created: true` の資産だけを、`temp-assets.json` のパスと突き合わせて削除する (読めなければ今の規則どおり削除しない)。記録したすべての資産が `removed: true` (または資産を1つも作らなかった) なら `temp-assets.json` を消す。消せない・削除できなかった資産がある場合は残し、`.gitignore` が無視し続ける
- 開始時の確認: ほかの run の `temp-assets.json` から、`removed` が `true` でないすべての資産 (`created` は問わない。`created: false` は「作られたか不明」) のパスを読み、今の `state.json` の扱いと同じく形を確かめ (4096文字以下の絶対パス)、**列挙するだけで削除しない** (今の規則のまま)。`report.md` にはパスを書かず、実行IDと資産の種類 (`worktree` / `snapshot round <N>`) だけを書いて「場所はその実行IDディレクトリの `temp-assets.json`」と添える。`temp-assets.json` が無い run (schema 7 以下を含む) はファイル名だけを列挙する
- run の終わり (最終判定・後片付けの後。終了の理由 (`auto_merge_eligible` / `human_required` / `failed`、途中での終了) に関係なく試みる):
  1. `state.json` と `report.md` を確定する
  2. 実行IDディレクトリ直下の通常ファイル (シンボリックリンクは辿らずに飛ばす。`temp-assets.json`・`.gitignore` を除く) の sha256 を取り、読み取り専用のものは書き込みを許して伏せ、成否に関係なく元の権限に戻し、伏せた後の sha256 を取って `redaction.txt` に書く
  3. 同じファイルに `--check` をかける
  4. `state.json` に `redaction` を書き (`state.json` は絶対パスを持たないので、伏せた後に書いてよい)、JSON とスキーマの検証をする。`"residual"` なら `report.md` と `residual_risks` に、伏せ残りのファイル名と「この実行IDディレクトリをコミットしない」を書く (ファイル名に絶対パスは無い)
- 途中で伏せない理由: 実行中に bash で実行するブロックのファイル (`*-block.txt`) と、ハッシュを取って比べる作業ツリー差分のファイルを変えてしまうため。`reviewer-round<N>.sha256`・`report.md`・`local_diff` の値は伏せる前のもので、`redaction.txt` が伏せた後との対応を残す。`redaction.txt` は改ざんの検知を目的にしない (同じ権限で書き換えられる)
- 中断した run の記録は伏せられないまま残る (`redaction: null`)。受け入れる境界として、それを Claude Code からコミットしようとすると worker A の hook (`.aidd/` の一時ディレクトリの絶対パス) と #258 の hook (ホームのパス) が止める。Claude Code を通さないコミットは止まらないので、doctor の案内 (実行の記録を `.gitignore` に入れる) と雛形の CI が残りを受け持つ。CI は push の後に走るので、履歴に入る前に止めるのは `.gitignore` と hook だけである (templates/README.md にそう書く)
- 同時実行: 実行IDごとに別のディレクトリなので、`temp-assets.json` と伏せ字は run の間で競合しない。ほかの run の伏せ字の最中に開始時の確認が `state.json` を読むと、形の検証で「読めない」になりファイル名だけを列挙する (害は無い)

## エラー処理

| 失敗 | 対処 |
|---|---|
| `.gitignore`・`temp-assets.json` を書けない、または `temp-assets.json` が無視されない | 一時資産を作らず `failed` (今の「作成前の書き込みに失敗」と同じ) |
| ほかの run の `temp-assets.json` が無い・壊れている | ファイル名だけを `report.md` に列挙し、削除しない |
| 伏せ字スクリプトが無い・失敗した・`--check` が1 | 最終判定は変えない (判定はレビューの結果で、記録の書式ではない)。`redaction: "residual"`、`report.md` と `residual_risks` に伏せ残りを書く。黙って成功にしない |
| 伏せた後の `state.json` が JSON・スキーマの検証を通らない | `status` を `failed` にはせず (判定を変えない)、`report.md` に書く。PR 前の確認はその証跡を数えず警告になる (安全側) |
| doctor の `git check-ignore` が 0・1 以外で終わる | その行を「未確認」と書く |
| doctor: git のリポジトリでない | skip |
| 雛形の CI が当たる | file:line だけを出して1で終わる (今のスクリプトのまま。公開の CI のログに値を出さない) |
| 雛形の CI の検査スクリプトを PR が書き換える | 防がない。PR のレビューで見る範囲とし、保護したい利用側は CODEOWNERS で `scripts/check-local-paths.sh` と workflow を守る (templates/README.md に1行) |

## 運用

- 版は 0.120.0。同じコミットで更新するもの: 3つの `plugin.json`、`CHANGELOG.md`、`README.md` の索引と運用ルール7、`templates/README.md`、`.github/workflows/validate.yml` (`check-local-paths` のパス・shellcheck の引数・contract-tests の matrix に新しいテスト)、`.claude/CLAUDE.md` (Commands・テストの一覧と本数)、doctor の description を変えるので `python3 scripts/generate-asset-index.py`
- `state.json` の版を 8 に上げる。PR 前の確認 (`tool-reminder.sh`) は `schema_version` 5 以上を数えていて、パスのキーを読まないので影響しない
- worker A・B の PR が先にマージされてから、本 PR のテストの依存する部分が通る。テストは両方の仕組みを実際に動かし、無ければ理由を出して落ちる (飛ばさない)。並行する PR の版はマージの順に振るので、マージ前に main の版を確かめ直す
- ロールバックは本 PR の revert で足りる (利用側に移行するデータは無い)。利用側にコピーした雛形には届かない (上の「やらないこと」)
