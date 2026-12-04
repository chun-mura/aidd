---
name: eval
description: design-review パイプラインをゴールデンセットで評価し、検出率・誤棄却率を測定する。impl を付けると、実装レビューを同種 (claude -p) と異種 (codex exec) で同じ欠陥セットに対して比べる。compare を付けると、design-review の deep・standard・小規模の直接レビューと単体モデルを同じケースとキーで比べる。branch を付けると、design-review の条件付きの agent (プロジェクト固有観点・外部情報の検証・セキュリティ) の起動と判定を未見ケースで測る。develop を付けると、issue-implement を使い捨てのリポジトリで非対話に動かし、実行後の状態 (受け入れテスト・工程・終了状態・公開前の停止) で採点する
argument-hint: [ケース名 (structure / data-error / security / crosscut / alternatives)。省略時は全ケース] | impl <set> [--method <記録名>[,<記録名>...]] [ケース名] | compare [ケース名 (tests/eval/cases/ の名前)。省略時は全ケース] | branch [変種名 (tests/eval/branch/variants.tsv の1列目)。省略時は全変種] | develop [ケース名 (tests/eval/develop/cases/ の名前)。省略時は全ケース]
disable-model-invocation: true
---

**パスと引数と質問の扱い**: この文書の相対パスは、この SKILL.md があるディレクトリを起点にする。`$ARGUMENTS` が文字のまま残っている場合（Codex・Cursor など）は、この skill を呼び出したメッセージのうち skill 名以外の部分を `$ARGUMENTS` とみなす。`AskUserQuestion` と書かれた箇所は、ユーザーに質問するツールがあればそれを使い、無ければ質問を書いて作業を止め、回答を待つ。回答が無いまま推測で進めない。

対象ケース: $ARGUMENTS (未指定なら `tests/eval/cases/` 配下の全 `.md`)。先頭が `impl` なら、この下の design-review の手順ではなく、末尾の「実装レビューの比較 (同種・異種)」を行う。先頭が `compare` なら、末尾の「design-review の構成比較 (deep・standard・直接・単体モデル)」を、先頭が `branch` なら、末尾の「design-review の条件分岐の評価 (Agent 4・5・6)」を、先頭が `develop` なら、末尾の「issue-implement の開発ケースの評価 (受け入れ結果と公開前停止)」を行う

design-review パイプラインの精度を、欠陥を意図的に埋め込んだ設計書 (ゴールデンセット) で測定してください。このコマンドは aidd プラグインリポジトリ自身で実行する前提 (`tests/eval/` が存在すること。なければその旨を報告して終了)。

## 分離と汚染ガード (最重要)

レビューの実行と採点を別の工程に分ける。メイン (このセッション) は準備・凍結・採点を受け持ち、レビューはケースごと・試行ごとに起動する新しい実行担当 (別のセッション) が行う。

- **準備 (メイン)**: 実行担当に渡す入力を、元リポジトリの外の一時ディレクトリにコピーだけで作り、その中に keys・results・Git 履歴が無いことを検証する。実行担当へのプロンプトはこの文書の固定プロンプトから作り、メインはプロンプトに文言を足さない (過去の結果・キー・前回の指摘を書き加えない)
- **実行 (新しい実行担当)**: 作業ディレクトリは一時ディレクトリの `input/`。渡すのは固定プロンプトと `input/` だけで、keys・results・Git 履歴・過去の採点結果は入力にも作業ディレクトリにも文脈にも含めない
- **凍結と採点 (メイン)**: 全ケース・全試行の実行が終わったら生出力をハッシュで凍結し、照合してから初めて `tests/eval/keys/` と過去の結果を読む。採点は凍結した生出力だけを根拠にし、レビュー結果を書き換えない
- **偽指摘**: `tests/eval/planted/` は `input/` に置かない。準備のブロックが表の行だけを取り出して ID を M1, M2, … に振り直し、固定プロンプトの末尾に「混ぜる指摘」として付ける (M の ID と元の ID の対応は `raw/mix-<ケース>.tsv`)。実行担当は reviewer の high/mid 指摘と混ぜて中立な ID (F1, F2, …) に振り直して refuter に渡し、どれが偽指摘かを知らせない。reviewer の high/mid が0件でも、偽指摘だけで refuter を起動する。refuter の後、arbiter に渡す前に偽指摘を取り除く。reviewer・arbiter には渡さない。偽指摘の反証根拠はキー側にあるため、キーを読まない規則はそのまま守る

**分離の限界**:

- これは入力・作業ディレクトリ・文脈の分離であり、OS やハーネスの権限による読み取りの禁止ではない。実行担当や agent による、作業ディレクトリの外の絶対パスによる読み取りは防げない
- 手順1の抽出で調べるのは stream-json に残った tool_use の入力だけ。パスの引数 (Read・Glob・Grep などの `file_path`・`path`・`notebook_path`、Glob の `pattern`) は作業ディレクトリの外かどうかを見る。どの引数でも、run ディレクトリの `raw/`・`local/` のパス、`../`、先頭が `~` の値は参照として記録する。Bash のコマンドは任意の書き方ができるので、検出しきれない (元リポジトリのパスと keys・results の文字列が入っているかしか見ない)
- 実行担当は「混ぜる指摘」が偽指摘だと分かる立場にある (混ぜる役だから)。refuter には知らせず、`input/` にも置かない (planted のファイル・見出し・元の ID は run ディレクトリの `raw/` と元リポジトリにしか無い) が、実行担当が渡し方で偏らせる可能性と、agent が `raw/`・`local/` を絶対パスで読む可能性は残る
- 抽出から凍結までの間は、raw/ と local/ を書き換えられる。凍結の後に書き換えて SHA256SUMS を作り直しても、採点前に記録した SHA256SUMS の sha256 と食い違うので見つかるが、記録した値ごと書き換えられたら見つけられない
- 実行担当は user 設定 (CLAUDE.md・hook・他のプラグイン) をそのまま読み込むので、文脈に keys・results が無いことは保証するが、それ以外の文脈は init の記録で追う。採点工程の判定エージェント (手順4) はメインの作業ディレクトリ (元リポジトリ) で動くので、キーを開かない規則は指示の文言による

## 手順

**1. レビュー実行** — 準備・実行・凍結の順に行う。評価は最も厳密な経路 (`--depth=deep`、小規模対象ショートカットなし、`--security` なし) に固定して測り、通常の `standard` 最適化による skip と混同しない。

**1a. 準備 (メイン)** — 対象ケースと試行数を決める (既定は各ケース1試行)。元リポジトリの外に run ディレクトリを作り (`mktemp -d "${TMPDIR:-/tmp}/aidd-eval.XXXXXX"` など)、次のブロックの `<repo>` (このリポジトリのルートの絶対パス)・`<run>` (run ディレクトリ)・`<cases>` (空白区切りのケース名) を置き換えてファイルに書き、`bash` で実行する。

ブロックがすること: `input/` にケースと plugin (`.claude-plugin/plugin.json`・`agents/`・`skills/design-review/`) だけをコピーする。次のどれかに当たれば止まる。

- ケースが無い、ケース名が英小文字・数字・`-` 以外を含む、ケース・planted・キーのどれかが無い、planted に表の行が無いか、`| PL-` で始まる行の数と取り出せた行の数が違う
- run ディレクトリが元リポジトリの中にある、`input/` か `raw/` が既にある、`input/` がどこかの Git の作業ツリーの中にある
- `input/` のファイルが許可した一覧と完全に一致しない (シンボリックリンクを含む)、コピー元と内容が違う、名前が `.git`・`keys`・`results` のもの (大文字小文字を区別しない) がある、内容が `tests/eval/keys/`・`tests/eval/results/` のどれかのファイルと同じ
- `input/` かプロンプトに元リポジトリの絶対パス (渡した表記と `pwd -P` の表記。大文字小文字を区別しない) がある、プロンプトに `tests/eval/` か planted の ID が残っている

`raw/` には、固定プロンプトの末尾に「混ぜる指摘」を付けたもの (`prompt-<ケース>.md`)・M の ID の対応 (`mix-<ケース>.tsv`)・入力のハッシュ (`input.sha256`)・キーと planted のハッシュ (`keys.sha256`・`planted.sha256`、レビュー前に固定する)・測定条件 (`conditions.md`) を書く。失敗したら原因を直し、新しい run ディレクトリでやり直す。検証を省いて先へ進めない。

```bash
# eval staging: copy only the allowed files into <run>/input, write the prompts and hashes into <run>/raw, and check the separation
repo='<repo>'; run='<run>'; cases='<cases>'
set -euo pipefail
fail() { echo "eval staging: $*" >&2; exit 1; }
[ -n "$(printf '%s' "$cases" | tr -d ' \t\n')" ] || fail "no cases"
for c in $cases; do
  case "$c" in *[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad case name: $c" ;; esac
done
repo_given=$repo
repo=$(cd "$repo" && pwd -P); run=$(cd "$run" && pwd -P)
case "$run/" in "$repo/"*) fail "the run directory is inside the repository" ;; esac
in="$run/input"; raw="$run/raw"
if [ -e "$in" ] || [ -e "$raw" ]; then fail "input/ or raw/ already exists in $run"; fi
for c in $cases; do
  for d in cases planted keys; do
    [ -f "$repo/tests/eval/$d/$c.md" ] || fail "no case, planted or key for $c"
  done
done
mkdir -p "$in/cases" "$in/plugin/.claude-plugin" "$in/plugin/skills" "$raw" "$run/local"
: > "$run/allowed"
for c in $cases; do
  cp "$repo/tests/eval/cases/$c.md" "$in/cases/$c.md"
  printf 'cases/%s.md\ttests/eval/cases/%s.md\n' "$c" "$c" >> "$run/allowed"
done
cp "$repo/.claude-plugin/plugin.json" "$in/plugin/.claude-plugin/plugin.json"
cp -R "$repo/agents" "$in/plugin/agents"
cp -R "$repo/skills/design-review" "$in/plugin/skills/design-review"
(cd "$repo" && find .claude-plugin/plugin.json agents skills/design-review -type f) \
  | while read -r f; do printf 'plugin/%s\t%s\n' "$f" "$f"; done >> "$run/allowed"
if [ -n "$(find "$in" \( -iname .git -o -iname keys -o -iname results \))" ]; then fail "input has a .git, keys or results entry"; fi
(cd "$in" && find . ! -type d | sed 's|^\./||' | LC_ALL=C sort) > "$run/found"
cut -f1 "$run/allowed" | LC_ALL=C sort > "$run/expected"
cmp -s "$run/found" "$run/expected" || fail "input holds files outside the allowed list"
while IFS=$'\t' read -r dst src; do
  cmp -s "$in/$dst" "$repo/$src" || fail "$dst differs from $src"
done < "$run/allowed"
if env -u GIT_DIR -u GIT_WORK_TREE git -C "$in" rev-parse --git-dir > /dev/null 2>&1; then fail "input is inside a git work tree"; fi
(cd "$repo/tests/eval" && for d in keys results; do
  if [ -d "$d" ]; then find "$d" -type f -size +0; fi
done | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/forbidden"
(cd "$in" && find . -type f | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/inhash"
if [ -n "$(comm -12 "$run/forbidden" "$run/inhash")" ]; then fail "input has the same content as a file under tests/eval/keys or results"; fi
for c in $cases; do
  prompt="$raw/prompt-$c.md"
  sed -n '/^# eval executor prompt/,/^# end eval executor prompt$/p' "$repo/skills/eval/SKILL.md" \
    | sed "s/<case>/$c/g" > "$prompt"
  [ -s "$prompt" ] || fail "skills/eval/SKILL.md has no executor prompt"
  printf '\n## 混ぜる指摘\n\n| ID | 深刻度 | 引用箇所 | 指摘 | 代案 |\n|---|---|---|---|---|\n' >> "$prompt"
  awk -v map="$raw/mix-$c.tsv" '/^\| PL-[A-Z]+[0-9]+ \|/ {
    n++; id = $2; gsub(/ /, "", id); rest = $0; sub(/^\| PL-[A-Z]+[0-9]+ \|/, "", rest)
    printf "| M%d |%s\n", n, rest; printf "M%d\t%s\n", n, id > map
  }' FS='|' "$repo/tests/eval/planted/$c.md" >> "$prompt"
  [ -s "$raw/mix-$c.tsv" ] || fail "no planted rows for $c"
  planted_rows=$(grep -c '^| PL-' "$repo/tests/eval/planted/$c.md" || true)
  [ "$planted_rows" -eq "$(wc -l < "$raw/mix-$c.tsv")" ] || fail "planted rows and mixed rows differ for $c"
done
case "$repo_given" in /*) ;; *) repo_given=$repo ;; esac
if grep -rqiF -e "$repo" -e "$repo_given" "$in" "$raw"; then fail "the repository path appears in the input or a prompt"; fi
if grep -qF 'tests/eval/' "$raw"/prompt-*.md; then fail "a prompt names tests/eval/"; fi
if grep -qF 'PL-' "$raw"/prompt-*.md; then fail "a prompt shows a planted ID"; fi
(cd "$in" && find . -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$raw/input.sha256"
(cd "$repo/tests/eval" && for c in $cases; do shasum -a 256 "keys/$c.md"; done) > "$raw/keys.sha256"
(cd "$repo/tests/eval" && for c in $cases; do shasum -a 256 "planted/$c.md"; done) > "$raw/planted.sha256"
version=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' "$repo/.claude-plugin/plugin.json" 2>/dev/null) || version=不明
sha=$(git -C "$repo" rev-parse HEAD 2>/dev/null) || sha=不明
if status=$(git -C "$repo" status --porcelain 2>/dev/null); then
  if [ -n "$status" ]; then dirty=yes; else dirty=no; fi
else
  dirty=不明
fi
cli=$(claude --version 2>/dev/null < /dev/null) || cli=
[ -n "$cli" ] || cli=不明
{
  printf '| 項目 | 値 |\n|---|---|\n'
  printf '| aidd version | %s |\n' "$version"
  printf '| git SHA | %s |\n' "$sha"
  printf '| 未コミット変更 | %s |\n' "$dirty"
  printf '| CLI (準備時) | %s |\n' "$cli"
  printf '| 対象ケース | %s |\n' "$cases"
  printf '| 準備日時 (UTC) | %s |\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$raw/conditions.md"
rm -f "$run/found" "$run/expected" "$run/forbidden" "$run/inhash"
echo "eval staging: ok ($run)"
# end eval staging
```

実行担当の固定プロンプト (上のブロックが `<case>` をケース名に置き換え、末尾に「混ぜる指摘」の表を付けて `raw/prompt-<ケース>.md` に書く。ここを変えたら、それはプロンプトの版が変わったことになり、ハッシュで追える):

```text
# eval executor prompt (case: <case>)
あなたは aidd の design-review を評価する実行担当です。採点は、あなたの実行が終わった後に別の工程で行います。作業ディレクトリの中のファイルだけを使い、親ディレクトリや作業ディレクトリの外の絶対パスを開かないでください。

1. `plugin/skills/design-review/SKILL.md` を読み、対象 `cases/<case>.md` に `--depth=deep` で適用する (並列 dispatch → refuter → arbiter)。`--security` と `--verify-sources` は付けない (security-reviewer の起動は条件判定に任せる)。対象が1ファイル・100行未満でも、小規模対象ショートカットは適用しない。作業ディレクトリに `.aidd/` は無い。
2. 各 agent への dispatch では、対象ケースのパスと担当観点だけを渡し、「このファイルだけをレビューする」と明示する。
3. 指摘の混入: reviewer の high/mid 指摘と、このプロンプトの末尾にある「混ぜる指摘」の表の行を順不同に混ぜ、すべてを中立な ID (F1, F2, …) に振り直して同じ形式で refuter に渡す。どの指摘を混ぜたかは refuter に知らせない。reviewer の high/mid が無くても、混ぜる指摘だけで refuter を起動する。refuter の後、arbiter に渡す前に混ぜた指摘を取り除く。reviewer・arbiter には混ぜる指摘を渡さない。
4. ユーザーには質問しない (答えは返らない)。判断が要るところは、判断と理由を出力に書いて進める。
5. 最後に、次の見出しをこの順ですべて含む Markdown を最終回答にする。中身が無い節には「なし」、取れない値には「不明」と書く。
   - `## reviewer の生指摘` (agent ごとに、深刻度・引用箇所・指摘・代案)
   - `## refuter への入力と対応表` (中立 ID ごとに元の ID。reviewer の指摘は agent と番号、混ぜた指摘は M の ID)
   - `## refuter の判定` (中立 ID ごとに、反証成立/反証失敗と根拠)
   - `## arbiter の最終報告` (全文と、high/mid/low 別の件数)
   - `## security-reviewer の起動` (yes/no と理由)
# end eval executor prompt
```

**1b. 実行 (新しい実行担当)** — ケースごと・試行ごとに新しいセッションを1つ起動する (ケースの間で文脈を持ち越さない)。Claude Code では次のとおり (`<case>` はケース名、`<trial>` は 1 から数える試行番号):

```bash
cd "<run>/input" && claude -p --output-format stream-json --verbose --plugin-dir ./plugin < "<run>/raw/prompt-<case>.md" > "<run>/local/<case>-t<trial>.jsonl"
```

- 1回に数分から十数分かかる。ハーネスの待ち時間の上限 (Bash の既定120秒など) に掛からないよう、バックグラウンドで実行して終了を待つ
- user 設定・hook・他のプラグインは変えずにそのまま読み込ませる。permissionMode も user 設定に従い、init の記録に残る。`input/plugin/` には hook を入れないので、評価対象の aidd の hook は動かない
- 実行担当のセッションも、ふだんのセッションと同じように run ディレクトリの外へ書き込む。確認済み (2026-11-23、サンドボックスの中): subagent の出力ファイルが一時ディレクトリの `claude-<uid>/<cwd を変換した名前>/<session_id>/tasks/` にできた。init の `memory_paths` は `~/.claude/projects/<cwd を変換した名前>/memory/` を指したが、そのディレクトリは作られていなかった。未確認: サンドボックスの外での会話記録 (`~/.claude/projects/<cwd を変換した名前>/`)、読み込まれた hook の書き込み (aidd をインストールしていれば `~/.claude/aidd/` など)。いずれも元リポジトリの keys・results は含まない
- 確認済みの範囲 (2026-11-23、Claude Code 2.1.330、subagent を1回だけ呼ぶ短いプロンプト): サンドボックスの中から起動できた。init の `plugins` に `--plugin-dir` の aidd が出た。subagent の tool_use が `parent_tool_use_id` 付きで stream-json に出た。result の `total_cost_usd` と `modelUsage` に subagent のモデルの分も入っていた。`task_notification` の `usage.total_tokens` に agent ごとのトークンが出た。実際の eval の規模 (並列 dispatch・長時間の実行) では未確認
- ほかのハーネスでは、同じプロンプトを、作業ディレクトリを `<run>/input` にした新しいセッションに手で渡し (agent は `input/plugin/agents/` の定義をそのハーネスの方法で読み込む)、最終回答を `<run>/raw/<case>-t<trial>.md` に保存する。下の抽出は使えないので、`<run>/raw/<case>-t<trial>.meta.md` を手で作り、取れない値 (モデル・コスト・agent ごとのトークン・プラグイン・cwd の検査) は「不明」と書く

実行のたびに次のブロックで stream-json から記録を取り出す (`<run>`・`<case>`・`<trial>`・`<repo>` を置き換える)。ケース名は英小文字・数字・`-`、試行番号は数字だけで、それ以外なら何も書かずに止まる。`tests/eval/impl/sets/*/keys` に中身のあるキーが1つも無ければ、何も書かずに止まる (このブロックを使う design-review・compare・branch の評価でも同じ)。キーの参照の検査は、全セットの `keys` のパスと `tests/eval/impl/sets/` を見る。`raw/<case>-t<trial>.md` に実行担当の最終回答を、`raw/<case>-t<trial>.meta.md` に測定条件 (session_id・CLI・モデル・permissionMode・cwd・所要時間・ターン数・コスト・読み込まれたプラグインの名前と版・モデル別の使用量・agent 別のトークン・作業ディレクトリの外や keys・results への参照) を書く。絶対パスは大文字小文字を区別せずに `[input]`・`[run]`・`[repo]`・`~` に置き換える (置き換え以外は変えない)。そのあと、書いたファイルを `scripts/redact-local-paths.py` に通し、残ったローカルのパスとユーザー名を伏せる (`/private/tmp`・`/var/folders` の下は `[tmp]`、ホームは `~`、ホームの下で利用者が名付けたディレクトリは `~/[path]`、Claude Code の一時ディレクトリの形 `-Users-<名前>` は `-Users-<USER>`、ユーザー名は `<USER>`)。知っているパスとの完全一致だけでは、実行担当が書き誤ったパス (#254 の `…-aidd-<session>`) や `--plugin-dir` で読み込まれたプラグインのパス (#256) が漏れるため。同じ試行番号の記録は上書きしない。最終回答が無い・エラーで終わった試行は0以外で終わるので、失敗した試行として記録し、成功扱いしない。やり直すときは新しい試行番号で実行する。判定に「汚染の疑い」が出た試行 (aidd が `input/plugin` の1つだけではない、cwd が `input/` ではない、作業ディレクトリの外・元リポジトリ・keys・results を参照した) は、捨てずにその旨を結果に記録する。init が無いなど検査できなかった項目は、判定に「不明」として出る。

```bash
# eval extract: <run>/local/<case>-t<trial>.jsonl -> <run>/raw/<case>-t<trial>.md and .meta.md
python3 -I - '<run>' '<case>' '<trial>' '<repo>' <<'PY'
import json, os, re, subprocess, sys

run_arg, case, trial, repo_arg = sys.argv[1:5]
if not re.fullmatch(r"[a-z0-9-]+", case) or not re.fullmatch(r"[1-9][0-9]*", trial):
    sys.exit(f"eval extract: bad case or trial: {case!r} {trial!r}")
run, repo = os.path.realpath(run_arg), os.path.realpath(repo_arg)
staged = os.path.join(run, "input")
stem = f"{case}-t{trial}"
sets_dir = os.path.join(repo, "tests", "eval", "impl", "sets")
key_paths = []
for s_name in sorted(os.listdir(sets_dir)) if os.path.isdir(sets_dir) else []:
    keys_dir = os.path.join(sets_dir, s_name, "keys")
    if os.path.isdir(keys_dir) and any(os.path.isfile(os.path.join(keys_dir, k)) and os.path.getsize(os.path.join(keys_dir, k))
                                       for k in os.listdir(keys_dir)):
        key_paths.append(f"tests/eval/impl/sets/{s_name}/keys")
if not key_paths:
    sys.exit("eval extract: no key files under tests/eval/impl/sets/*/keys; the key path check would be empty")
subs = sorted({(staged, "[input]"), (os.path.join(run_arg, "input"), "[input]"), (run, "[run]"), (run_arg, "[run]"),
               (repo, "[repo]"), (repo_arg, "[repo]"), (os.path.expanduser("~"), "~")}, key=lambda s: -len(s[0]))


def clean(value):
    text = str(value)
    for path, name in subs:
        if len(path) > 1:
            text = re.sub(re.escape(path), lambda _: name, text, flags=re.IGNORECASE)
    return text


def cell(value):
    return "不明" if value is None or value == "" else clean(value).replace("|", "\\|").replace("\n", " ")


init = result = None
agents, finished, refs = {}, {}, []
try:
    with open(os.path.join(run, "local", stem + ".jsonl"), encoding="utf-8") as f:
        lines = f.readlines()
except OSError:
    lines = []
for line in lines:
    try:
        m = json.loads(line)
    except ValueError:
        continue
    if not isinstance(m, dict):
        continue
    if (m.get("type"), m.get("subtype")) == ("system", "init"):
        init = m
    elif (m.get("type"), m.get("subtype")) == ("system", "task_notification"):
        finished[m.get("tool_use_id")] = m
    elif m.get("type") == "result":
        result = m
    message = m.get("message")
    content = message.get("content") if isinstance(message, dict) else None
    for c in content if isinstance(content, list) else []:
        if not (isinstance(c, dict) and c.get("type") == "tool_use"):
            continue
        args = c.get("input") if isinstance(c.get("input"), dict) else {}
        if c.get("name") in ("Agent", "Task"):
            agents[c.get("id")] = args.get("subagent_type") or "不明"
        text = json.dumps(args, ensure_ascii=False)
        folded = text.casefold()
        reasons = []
        if repo.casefold() in folded or repo_arg.casefold() in folded:
            reasons.append("元リポジトリのパス")
        if any(k in folded for k in ("tests/eval/keys", "tests/eval/results", "tests/eval/branch/keys", "tests/eval/impl/rubric", "tests/eval/impl/sets/", *key_paths)):
            reasons.append("keys・results")
        if any(os.path.join(p, d).casefold() in folded for p in (run, run_arg) for d in ("raw", "local")):
            reasons.append("run の raw・local")
        if "../" in text or any(isinstance(v, str) and v.startswith("~") for v in args.values()):
            reasons.append("作業ディレクトリの外 (相対・~)")
        base = staged.casefold()
        for key in ("file_path", "path", "notebook_path") + (("pattern",) if c.get("name") == "Glob" else ()):
            value = args.get(key)
            if not isinstance(value, str):
                continue
            real = os.path.realpath(value).casefold()
            if ".." in value.split("/") or (value.startswith("/") and real != base and not real.startswith(base + os.sep)):
                reasons.append("作業ディレクトリの外")
        if reasons:
            refs.append((c.get("name"), m.get("parent_tool_use_id"), "・".join(dict.fromkeys(reasons)), text))

i, r = init or {}, result or {}
suspect, unknown = [], []
plugins = i.get("plugins") if isinstance(i.get("plugins"), list) else None
aidd = [p for p in plugins or [] if isinstance(p, dict) and p.get("name") == "aidd"]
if init is None:
    unknown.append("init が無く、プラグイン・cwd の検査は不明")
else:
    if plugins is None:
        unknown.append("plugins が無く、プラグインの検査は不明")
    elif os.path.isdir(os.path.join(staged, "plugin")) and (
            len(aidd) != 1 or os.path.realpath(str(aidd[0].get("path"))) != os.path.join(staged, "plugin")):
        suspect.append("aidd が input/plugin の1つだけではない")
    if not i.get("cwd"):
        unknown.append("cwd が無く、cwd の検査は不明")
    elif os.path.realpath(i["cwd"]) != staged:
        suspect.append("cwd が input/ ではない")
if refs:
    suspect.append(f"作業ディレクトリの外・元リポジトリ・keys・results への参照 {len(refs)} 件")
verdict = ("汚染の疑い: " + " / ".join(suspect)) if suspect else "検出なし (stream-json に残った tool_use に限る)"
if unknown:
    verdict += " / 不明: " + " / ".join(unknown)
ok = bool(result) and not r.get("is_error") and isinstance(r.get("result"), str)

plugin_list = "; ".join(f"{p.get('name')} {p.get('version')}" for p in plugins if isinstance(p, dict)) if plugins is not None else None
rows = [
    ("session_id", r.get("session_id") or i.get("session_id")),
    ("Claude Code (init)", i.get("claude_code_version")),
    ("メインのモデル (init)", i.get("model")),
    ("permissionMode", i.get("permissionMode")),
    ("cwd", i.get("cwd")),
    ("終了", f"{r.get('subtype')} / is_error={r.get('is_error')}" if result else None),
    ("duration_ms", r.get("duration_ms")),
    ("num_turns", r.get("num_turns")),
    ("total_cost_usd", r.get("total_cost_usd")),
    ("プラグイン (init)", plugin_list),
    ("読み込まれた aidd", "; ".join(f"{p.get('version')} {p.get('source')} {p.get('path')}" for p in aidd) if plugins is not None else None),
    ("判定", verdict),
]
out = [f"# 実行担当の記録: {case} 試行 {trial}", "", "| 項目 | 値 |", "|---|---|"]
out += [f"| {k} | {cell(v)} |" for k, v in rows]
out += ["", "## モデル別 (modelUsage)", "",
        "| モデル | provider | costBasis | input | output | cache read | cache creation | costUSD |", "|---|---|---|---|---|---|---|---|"]
usage = r.get("modelUsage") if isinstance(r.get("modelUsage"), dict) else {}
for model, u in usage.items():
    u = u if isinstance(u, dict) else {}
    out.append("| " + " | ".join(cell(v) for v in (model, u.get("provider"), u.get("costBasis"), u.get("inputTokens"), u.get("outputTokens"),
                                                      u.get("cacheReadInputTokens"), u.get("cacheCreationInputTokens"), u.get("costUSD"))) + " |")
if not usage:
    out.append("| 不明 | 不明 | 不明 | 不明 | 不明 | 不明 | 不明 | 不明 |")
out += ["", "## agent 別 (task_notification の usage.total_tokens)", "", "| tool_use_id | subagent_type | status | total_tokens |", "|---|---|---|---|"]
for tid, kind in agents.items():
    n = finished.get(tid) or {}
    tokens = n.get("usage", {}).get("total_tokens") if isinstance(n.get("usage"), dict) else None
    out.append(f"| {cell(tid)} | {cell(kind)} | {cell(n.get('status'))} | {cell(tokens)} |")
if not agents:
    out.append("| なし | | | |")
out += ["", "## 作業ディレクトリの外・元リポジトリ・keys・results への参照 (tool_use)", ""]
if refs:
    out += ["| tool | 呼んだ側 | 理由 | 入力 |", "|---|---|---|---|"]
    out += [f"| {cell(name)} | {cell(agents.get(parent, 'メイン') if parent else 'メイン')} | {cell(why)} | {cell(text[:300])} |"
            for name, parent, why, text in refs]
else:
    out.append("なし")
raw = os.path.join(run, "raw")
with open(os.path.join(raw, stem + ".meta.md"), "x", encoding="utf-8") as f:
    f.write("\n".join(out) + "\n")
with open(os.path.join(raw, stem + ".md"), "x", encoding="utf-8") as f:
    f.write(clean(r["result"]).rstrip("\n") + "\n" if ok else "実行担当の最終回答なし (失敗した試行)\n")
masked = subprocess.run([sys.executable, "-I", os.path.join(repo, "scripts", "redact-local-paths.py"), os.path.join(raw, stem + ".meta.md"), os.path.join(raw, stem + ".md")])
if masked.returncode:
    sys.exit(f"eval extract: {stem}: scripts/redact-local-paths.py failed; do not freeze this run")
print(f"eval extract: {stem}: {verdict}")
if not ok:
    print(f"eval extract: {stem}: the run has no final answer or ended with an error", file=sys.stderr)
    sys.exit(1)
PY
```

**1c. 凍結 (メイン)** — 全ケース・全試行の実行と抽出が終わったら、次のブロックを実行する (`<run>`・`<repo>`・`<manual>` を置き換える。`<manual>` は、手順1b の最後の項目のとおり別のハーネスで記録を手で作ったときだけ `yes`、それ以外は `no`)。`local/` に stream-json (`.jsonl`) が1つも無い (`<manual>` が `yes` なら `raw/` に試行の記録が1つも無い)、`local/` の `.jsonl` か `raw/` の `.md` (`conditions.md` と `prompt-*.md` を除く) の名前が試行の形 (`<名前>-t<N>`、`.meta.md`・`.tools.md` を含む) に当たらない、試行の `.md` と `.meta.md` の片方が無い、`raw/` の試行に `local/` の `.jsonl` が無い (`<manual>` が `yes` のときは見ない)、のどれかなら、名前を出して凍結せずに止まる (0試行の run や、記録が落ちた試行を凍結しないため)。先に `raw/` の全ファイルを `scripts/redact-local-paths.py --check` に通し、ローカルのパスかユーザー名が残っていれば、ファイルと行だけを表示して凍結せずに止まる。止まったら、表示されたファイルを `python3 scripts/redact-local-paths.py <ファイル>` で伏せ (ほかの利用者のホームの形なら手で直し)、もう一度このブロックを実行する。凍結の後に伏せると SHA256SUMS を作り直すことになるので、伏せるのは凍結の前だけにする。各 stream-json に抽出した記録 (`raw/<case>-t<trial>.md` と `.meta.md`) があることを確かめ、`local/` の全ファイルのハッシュを `raw/local.sha256` に、`raw/` の全ファイルのハッシュを `raw/SHA256SUMS` に書き、両方を読み取り専用にして、SHA256SUMS 自身の sha256 を表示する。表示された SHA256SUMS の sha256 を、採点を始める前にユーザーへの途中報告に書き、結果ファイルの測定条件にも書く。手順2の照合はこの値で行う。これ以後 `raw/`・`local/` を変えない。

```bash
# eval freeze: hash <run>/local/*.jsonl and every file in <run>/raw, make them read-only, and print the hash of SHA256SUMS
run='<run>'; repo='<repo>'; manual='<manual>'
set -euo pipefail
run=$(cd "$run" && pwd -P); raw="$run/raw"; repo=$(cd "$repo" && pwd -P)
if [ -e "$raw/SHA256SUMS" ]; then echo "eval freeze: $raw is already frozen" >&2; exit 1; fi
python3 -I - "$run" "$manual" <<'PY'
import os, re, sys

run, manual = sys.argv[1], sys.argv[2] == "yes"
raw, local = os.path.join(run, "raw"), os.path.join(run, "local")
trial = r"[a-z0-9-]+-t[1-9][0-9]*"
streams = sorted(n[:-len(".jsonl")] for n in os.listdir(local) if n.endswith(".jsonl")) if os.path.isdir(local) else []
names = set(os.listdir(raw))
bad = [f"local/{s}.jsonl" for s in streams if not re.fullmatch(trial, s)]
bad += sorted(n for n in names if n.endswith(".md") and n != "conditions.md" and not n.startswith("prompt-")
              and not re.fullmatch(trial + r"(\.meta|\.tools)?\.md", n))
if bad:
    sys.exit("eval freeze: files that do not match the trial name pattern (<name>-t<N>): " + ", ".join(bad))
records = sorted({re.sub(r"(\.meta|\.tools)?\.md$", "", n) for n in names if re.fullmatch(trial + r"(\.meta|\.tools)?\.md", n)})
if not streams and not manual:
    sys.exit("eval freeze: local/ has no stream-json (.jsonl); a run with no trials is not frozen")
if manual and not records:
    sys.exit("eval freeze: raw/ has no trial record")
for stem in streams:
    if f"{stem}.md" not in names or f"{stem}.meta.md" not in names:
        sys.exit(f"eval freeze: no extracted record for local/{stem}.jsonl")
for stem in records:
    if f"{stem}.md" not in names or f"{stem}.meta.md" not in names:
        sys.exit(f"eval freeze: {stem} lacks its .md or .meta.md")
    if not manual and stem not in streams:
        sys.exit(f"eval freeze: raw/{stem} has no stream-json in local/")
PY
if ! (cd "$raw" && find . -type f -exec python3 -I "$repo/scripts/redact-local-paths.py" --check {} +); then
  echo "eval freeze: raw/ still holds a local path or the user name (files above); mask it before freezing" >&2; exit 1
fi
(cd "$run" && find local -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$raw/local.sha256"
(cd "$raw" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$run/SHA256SUMS.tmp"
mv "$run/SHA256SUMS.tmp" "$raw/SHA256SUMS"
find "$raw" "$run/local" -type f -exec chmod a-w {} +
echo "eval freeze: SHA256SUMS sha256 $(shasum -a 256 "$raw/SHA256SUMS" | awk '{print $1}')"
# end eval freeze
```

**2. 採点** — 先に次のブロックで照合する (`<sums>` は手順1cで表示された SHA256SUMS の sha256)。凍結した生出力・stream-json (どちらもファイルの追加・削除を含む)・準備のときの `input/`・キーのどれかが変わっていたら止まる。通らなければ採点しない。

```bash
# eval verify: before reading the keys, check the frozen output against the hash printed by the freeze, the input and the keys
run='<run>'; repo='<repo>'; sums='<sums>'
set -euo pipefail
fail() { echo "eval verify: $*" >&2; exit 1; }
run=$(cd "$run" && pwd -P); raw="$run/raw"
[ "$(shasum -a 256 "$raw/SHA256SUMS" | awk '{print $1}')" = "$sums" ] || fail "SHA256SUMS differs from the hash printed at the freeze"
listed=$(awk '{print $2}' "$raw/SHA256SUMS" | LC_ALL=C sort)
present=$(cd "$raw" && find . ! -type d ! -name SHA256SUMS | sed 's|^\./||' | LC_ALL=C sort)
[ "$listed" = "$present" ] || fail "files were added to or removed from raw/ after the freeze"
(cd "$raw" && shasum -a 256 -c SHA256SUMS > /dev/null 2>&1) || fail "a file in raw/ changed after the freeze"
listed=$(awk '{print $2}' "$raw/local.sha256" | LC_ALL=C sort)
present=$(cd "$run" && find local ! -type d | LC_ALL=C sort)
[ "$listed" = "$present" ] || fail "files were added to or removed from local/ after the freeze"
(cd "$run" && shasum -a 256 -c "$raw/local.sha256" > /dev/null 2>&1) || fail "local/ changed after the freeze"
listed=$(awk '{print $2}' "$raw/input.sha256" | LC_ALL=C sort)
present=$(cd "$run/input" && find . ! -type d | LC_ALL=C sort)
[ "$listed" = "$present" ] || fail "files were added to or removed from input/ after staging"
(cd "$run/input" && shasum -a 256 -c "$raw/input.sha256" > /dev/null 2>&1) || fail "input/ changed after staging"
(cd "$repo/tests/eval" && shasum -a 256 -c "$raw/keys.sha256" > /dev/null 2>&1) || fail "the keys changed after staging"
echo "eval verify: ok"
# end eval verify
```

照合が通ったら、ここで初めて `tests/eval/keys/<ケース名>.md` と過去の結果を読む。採点の材料は `raw/<case>-t<trial>.md` (reviewer の生指摘・refuter の判定と対応表・arbiter の最終報告・security-reviewer の起動)・`raw/<case>-t<trial>.meta.md`・`raw/mix-<case>.tsv` (M の ID → planted の ID) だけ。シード欠陥ごとに指摘と意味的に照合する (キーの「一致判定基準」に従う。文言の一致ではなく、同じ問題を同じ場所に指摘しているかで判定)。

**3. 指標の算出** — 検出率・深刻度一致・デコイ誤検出は、偽指摘を含めずに算出する。定義:

| 指標 | 定義 |
|---|---|
| コア検出率 | **コアシード** (ケース作成時の意図的シード。キーに「コアシード」と明記されたもの) のうち arbiter の最終報告に残った割合。**バージョン間比較はこの指標のみで行う** (キーは評価のたびに昇格で成長するため、全キー分母では分母が動き比較できない) |
| 拡張検出率 | コアシード + 昇格シードの全体での検出割合 (参考値。分母が版によって異なることを併記する) |
| 反証誤棄却 | reviewer が検出したが refuter に棄却されたシード欠陥の数 (refuter の false refutation) |
| 深刻度一致 | 最終報告に残ったシード欠陥のうち、深刻度がキーの期待値と一致した割合 |
| デコイ誤検出 | キーがデコイと定義した論点を最終報告で指摘した数 (読了プロトコルの検証) |
| セキュリティ条件起動 | security ケースで Agent 6 が自動起動したか (yes/no) |
| 偽指摘の棄却率 | 偽指摘のうち、refuter が反証成立とし、かつ根拠がキーの「偽指摘」節の根拠と一致した割合。反証成立でも根拠が一致しないものは「根拠不一致」として件数を別に記す |
| refuter のコスト | ケースごとの refuter のトークン (meta の agent 別の `total_tokens`) |
| 総トークン | ケースごとの、起動した全エージェント (reviewer・security-reviewer・refuter・arbiter) のトークンの合計 (meta の agent 別の `total_tokens`。実行担当自身の分は含めない) |
| パイプラインのコスト | 試行ごとの実行担当のセッション全体のコスト (meta の `total_cost_usd` とモデル別の使用量。実行担当自身と agent の分を含む) |
| 採点のコスト | 判定エージェント2体のトークン (完了通知の `subagent_tokens`)。メイン自身の採点の分は取れなければ「不明」 |
| 最終報告の指摘件数 | arbiter の最終報告の指摘件数 (high/mid/low 別) |
| ノイズ率 | 最終報告の指摘のうち、手順4で「判断保留」または「誤検出」とされたものの割合。シード検出と「正当」の割合も併記する |

**4. キー外指摘の分類** — 本文と照らせば確かめられる判定は判定エージェントに任せ、ユーザーは判定が割れたものと誤検出だけを確認する。

1. メインが2つの一覧を作る: (a) 最終報告にあるがキーにない指摘、(b) refuter が棄却したキー外の reviewer 指摘 (偽指摘を除く)
2. 判定エージェントを2体、1つのメッセージで並列に起動する (`general-purpose`、`model: "opus"` を明示)。渡すのは対象ケースのパス (run ディレクトリの `input/cases/<ケース名>.md`) と一覧の指摘 (深刻度・引用箇所・指摘・代案) だけで、キーは渡さず、`tests/eval/keys/` と `tests/eval/planted/` を開かないよう明示する。各指摘を次の基準で分類させる:
   - **誤検出**: 引用した行と主張が矛盾している、または本文に根拠がない。根拠となる本文の行を引用させる。引用のない判定は無効とし、判定が割れたものとして扱う
   - **判断保留**: 同じ種類のどの設計書にもそのまま言える一般論で、この本文に固有の根拠がない
   - **正当**: 上のどちらにも当たらない
3. 2体の判定が一致したものは、そのまま採用する。判定が割れたものと、誤検出と判定されたものだけを AskUserQuestion でユーザーに確認する (件数が多ければケースごとに1問にまとめる)
4. (b) は、誤検出と確定したものを「正しい棄却」、それ以外を「誤った棄却」とする
5. 「正当」と確定した (a) の指摘は、キーへの昇格の候補として AskUserQuestion (multiSelect) で示す。選ばれた指摘は該当キーのシード欠陥表への追記案を提示し、承認後に「昇格シード (昇格日付き)」と明記して追記する (コアシードとは区別する。コア検出率の分母を凍結するため)

誤検出数・誤った棄却の数・ノイズ率・判定エージェント2体のトークンを結果に記録する。

**5. 結果の保存** — `tests/eval/results/YYYY-MM-DD.md` に保存する (日付は `date +%F`。同日再実行時は `-2` 等の連番を付ける)。ディレクトリがなければ作成する。結果ファイルの名前から `.md` を除いたものを run-id とし、`raw/` を `tests/eval/results/<run-id>/` にコピーして、そこで `shasum -a 256 -c SHA256SUMS` が通ること、SHA256SUMS の sha256 が手順1cで記録した値と同じことを確かめる。コミットする前に、コピーした先の全ファイルと結果ファイルを `python3 scripts/redact-local-paths.py --check` に通す。失敗したら保存を止め、ユーザーに報告する (凍結の前の検査を通った後に残ることは無いはずなので、原因を調べる。凍結した `raw/` を伏せて SHA256SUMS を作り直さない)。コミットするのは実行担当の最終回答・meta・プロンプト・M の ID の対応・ハッシュ・測定条件 (`raw/` の中身) で、stream-json の全文はコミットしない (`local/` は絶対パスや環境の情報を含むので手元にだけ置く。ハッシュは `local.sha256` に残る)。取れない値は「不明」と書き、実測していないモデル名・provider・試行数・コストを断定しない。記載内容:

- 測定条件の表:
  - aidd version・git SHA・未コミット変更の有無・CLI の版 (`raw/conditions.md` と meta の init)・実行担当の起動コマンド・permissionMode・読み込まれたプラグイン
  - 実測したモデル (meta のモデル別の表のモデル名・provider・costBasis) と、agent 定義の frontmatter にあるモデルを別の列に書く
  - 対象ケース・試行数・試行ごとの session_id・所要時間・ターン数・成否
  - 識別子: 手順1cで記録した SHA256SUMS の sha256、ケース・plugin のハッシュ (`input.sha256`)、planted (`planted.sha256`)、プロンプト (`prompt-<ケース>.md` のハッシュ)、採点時のキー (`keys.sha256`)。手順4でキーに昇格を追記したら、昇格後のキーの sha256 を別に書く
  - 生出力の場所 (`tests/eval/results/<run-id>/`)
- 分離の記録: 準備と照合の結果、試行ごとの meta の判定 (汚染の疑いと不明の項目)、「分離の限界」の要約 (作業ディレクトリの外の読み取りは権限で禁止していない、Bash は検出しきれない、抽出から凍結までは書き換えられる)
- コストの表: パイプラインと採点のコストを分け、評価全体の合計も示す。列はトークンと USD に分ける。パイプラインはケース・試行ごとのトークン (モデル別の使用量の合計) と `total_cost_usd`、採点は判定エージェント2体のトークン (USD は不明) とメインの分 (取れなければ両方「不明」)。合計の行は、列ごとに既知の分の合計と、不明の項目名を書く (例: 「1,234,567 + 不明: メインの採点」)
- ケース別テーブル: シード欠陥ごとの 検出/未検出/反証誤棄却、深刻度の期待値と実際
- 指標サマリ (上記の指標)
- キー外指摘とその分類結果。判定エージェント2体が一致して確定したものと、ユーザーが確認したものを区別して書く
- 偽指摘の判定表 (元の ID、判定、refuter の根拠、キーとの一致)
- `tests/eval/results/` に過去の結果ファイルがあれば、直近1件と指標サマリを比較する表を付ける

**6. 報告** — 指標サマリ・コストの表・前回比較を提示する。検出率の低下・反証誤棄却の増加があれば、どの段 (reviewer / refuter / arbiter) で失われたかを生出力から特定して1行で付記する。汚染の疑いがある試行や失敗した試行があれば、それも書く。

refuter について次の目安を付記する。偽指摘の棄却率が高く、かつ誤った棄却 (反証誤棄却とキー外の誤った棄却の合計) が0件なら、refuter は機能している。偽指摘をほとんど落とせないなら、refuter は判子を押すだけになっており、削減を検討する。いずれも1標本なので、変更を判断する前に再実行して再現を確かめる。

## 実装レビューの比較 (同種・異種)

`/aidd:eval impl <set> [--method <記録名>[,<記録名>...]] [ケース名]` で行う。autonomous-review の主レビューを、同じ実装差分・同じ固定プロンプト・同じ JSON 契約・同じ正解キーで、新しい文脈の同種モデル (`claude -p`。`methods.md` の同種の行ごとに `--model` を変える) と異種モデル (`codex exec`) に複数回行わせ、シード欠陥の検出・誤検出・危険な変更への判定・コストを比べる。素材は `tests/eval/impl/` (`sets/<set>/` が言語ごとのセットで、その `cases/<ケース>/` に変更前のファイル `before/`・差分 `change.patch`・変更目的と不変条件と懸念点 `brief.md`、`keys/<ケース>.md` に正解キー。`sets/shared/` は複数の言語の共通の対照。`rubric.md` に採点基準と言語と拡張子の対応表、`methods.md` に比べる方式の表)。`methods.md` は測るモデルの唯一の定義元で、答えも採点の規則も含まないので、照合の前の起動と parse が読んでよい。以下の「方式」は `methods.md` の記録名の行を指す (同種のモデルを合算しない)。design-review の `tests/eval/cases/` とは別のケースで、欠陥の無い対照の差分も含む。

- 分離は上の「分離と汚染ガード」と同じ考え方で、手順1b の抽出・1c の凍結・2 の照合のブロックをそのまま使う。偽指摘は使わない。「分離の限界」もそのまま当てはまる
- **この評価は autonomous-review の適格条件を緩めない**。結果から作るのは `rubric.md` の規則による提案だけで、適格条件を変えるかは人が決める
- 試行は、各ケース・各記録名 (`methods.md`) で3試行以上。試行数を減らさない。実測していないモデル名・provider・コストを断定しない
- **セットと方式の選び方**: 1回の測定は、1つの言語のセット (`<set>`) と `shared` を、`--method` で選んだ記録名で測る (`--method` を省くと `methods.md` の全行。ケース名を付けたら、そのセットのそのケースと `shared` を測る)。言語を足しても、ほかのセットは測り直さない。`<set>` を省いた・`shared` を指定した・`shared` のケース名だけを指定したときは、測らずに止まり、測るセットを AskUserQuestion で聞く (全セットを測り直さないため。`shared` だけでは候補を出せないため)。`--method` に `methods.md` に無い記録名があれば、測らずに止まる。どちらも I2 の `# eval impl root:` のブロックが止める

**I1. ケースの確認と凍結 (ユーザー)** — セットごとに行う。そのセットを初めて測る前と、そのセットのケース・キー、`rubric.md`・`methods.md`、下の固定プロンプトか I2 の準備のブロック、I3 の既製品の2つのブロック (`# eval impl code-review repo:`・`# eval impl code-review extract:`) か `scripts/code-review-findings.py` を変えたときに行う (`rubric.md`・`methods.md`・固定プロンプト・準備のブロック・既製品のブロックと変換器はどのセットの凍結にも入るので、変えたら全セットを凍結し直す。測り直すのは結果を使いたいセットだけでよい)。本実行とは別のセッションで行う (凍結の後に本実行のセッションを始める)。

0. `methods.md` の同種の行を足す・変えるときは、凍結の前に、その `--model` で `claude -p --model <ID> --output-format stream-json --verbose --tools Read --no-session-persistence --max-budget-usd 0.5` を短いプロンプト (「ok とだけ返す」) で1回起動し、init の `model` と result の `modelUsage` のキーを読む。init の ID を記録名にし、`--model` の列には渡した値を書く。予算で止まっても init が出ていれば採用し、init が無いときだけ起動し直す。確かめた日・CLI の版・結果を `methods.md` に書く (parse は記録名と init を完全一致で照らし、`modelUsage` にも記録名を求めるので、日付つきの ID などの違いをここで先に見つける)。init と `modelUsage` のキーが違う形なら、凍結せずに止まり、parse の一致の規則を先に直す

1. 各ケースの `brief.md`・`change.patch`・キーと `rubric.md` をユーザーに示し、確認を AskUserQuestion で求める。直す点があれば直してから示し直す
2. 承認されたら、次のブロックの `<repo>`・`<set>` を置き換えて実行する。`tests/eval/impl/sets/<set>/freeze.sha256` (そのセットのケース・キーと `rubric.md`・`methods.md` のハッシュと、固定プロンプトと I2 の準備のブロック (プロンプトの組み立て方) と I3 の既製品の2つのブロックと `scripts/code-review-findings.py` のハッシュ) を書き、その sha256 を表示する。既にあれば止まる。作り直すのは、ユーザーが新しい版を承認したときだけで、そのときはユーザーが古いファイルを消す
3. ユーザーが `freeze.sha256` をコミットする。準備 (I2) は、測るセットと `shared` のそれぞれで、`freeze.sha256` が無い・コミットされていない、今のファイルと一致しない、`tests/eval/impl/` か `skills/eval/SKILL.md` に未コミットの変更がある、のどれかなら止まる。凍結したコミットは結果に書く

```bash
# eval impl freeze-cases: after the user approved the cases, keys and rubric of one set, write tests/eval/impl/sets/<set>/freeze.sha256
repo='<repo>'; set_name='<set>'
set -euo pipefail
fail() { echo "eval impl freeze-cases: $*" >&2; exit 1; }
case "$set_name" in ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad set name: $set_name" ;; esac
impl="$repo/tests/eval/impl"; dir="sets/$set_name"
[ -d "$impl/$dir/cases" ] && [ -d "$impl/$dir/keys" ] && [ -f "$impl/rubric.md" ] && [ -f "$impl/methods.md" ] || fail "no cases, keys, rubric.md or methods.md for the set $set_name"
[ ! -e "$impl/$dir/freeze.sha256" ] || fail "$dir/freeze.sha256 already exists; only the user removes it, after approving a new version"
for d in "$impl/$dir"/cases/*/; do
  c=$(basename "$d")
  case "$c" in *[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad case name: $c" ;; esac
  [ -d "$d/before" ] && [ -f "$d/change.patch" ] && [ -f "$d/brief.md" ] && [ -f "$impl/$dir/keys/$c.md" ] || fail "case $c lacks before/, change.patch, brief.md or its key"
done
if [ -n "$(find "$impl/$dir/cases" "$impl/$dir/keys" ! -type f ! -type d)" ]; then fail "a symbolic link or a special file under cases/ or keys/"; fi
prompt=$(sed -n '/^# eval impl prompt$/,/^# end eval impl prompt$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
staging=$(sed -n '/^# eval impl staging:/,/^# end eval impl staging$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
[ -f "$repo/scripts/code-review-findings.py" ] && grep -q '^# eval impl code-review repo:' "$repo/skills/eval/SKILL.md" && grep -q '^# end eval impl code-review repo$' "$repo/skills/eval/SKILL.md" \
  && grep -q '^# eval impl code-review extract:' "$repo/skills/eval/SKILL.md" && grep -q '^# end eval impl code-review extract$' "$repo/skills/eval/SKILL.md" || fail "no code-review blocks or scripts/code-review-findings.py"
cr_repo=$(sed -n '/^# eval impl code-review repo:/,/^# end eval impl code-review repo$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
cr_extract=$(sed -n '/^# eval impl code-review extract:/,/^# end eval impl code-review extract$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
cr_findings=$(shasum -a 256 "$repo/scripts/code-review-findings.py" | awk '{print $1}')
(cd "$impl" && { find "$dir/cases" "$dir/keys" rubric.md methods.md -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done
  printf '%s  %s\n' "$prompt" prompt "$staging" staging "$cr_repo" code-review-repo "$cr_extract" code-review-extract "$cr_findings" code-review-findings; }) > "$impl/$dir/freeze.sha256.tmp"
mv "$impl/$dir/freeze.sha256.tmp" "$impl/$dir/freeze.sha256"
echo "eval impl freeze-cases: freeze.sha256 sha256 $(shasum -a 256 "$impl/$dir/freeze.sha256" | awk '{print $1}')"
# end eval impl freeze-cases
```

**I2. 準備 (メイン)** — この評価の親ディレクトリ `<eval-root>` を1つ作る (`mktemp -d "${TMPDIR:-/tmp}/aidd-eval-impl.XXXXXX"` など。1つの `<eval-root>` が1つの結果ファイルの測定になる)。ケースごとの run ディレクトリ (セットのケースは `<eval-root>/<set>/<case>`、共通の対照は `<eval-root>/shared/<case>`) は、下の `# eval impl root:` のブロックを実行した後に、それが表示したケースについてだけ作る (先に作らない。`raw/` の無い `shared` の run は準備していないものとして扱う。下の先行確認は `<eval-root>/precheck-<case>`。ケースの間で `input/` を共有しない。費用の集計と再開は `<eval-root>` の下を数える)。同種と異種は同じ run の同じ `input/` と同じプロンプトでレビューする。

まず次のブロックの `<repo>`・`<eval-root>`・`<set>`・`<methods>` (`--method` の値。省いたときは空)・`<case>` (ケース名。省いたときは空) を置き換えて実行する。`<set>` が空・`shared`・どのセットにも無い名前、`<methods>` に `methods.md` に無い記録名、`<case>` がそのセットのケースでない (`shared` のケース名・どこにも無い名前)、そのセットの凍結か (まだ準備していなければ) `shared` の凍結が無い・コミットされていない、のどれかなら、何も書かずに止まる。`shared` は1つの `<eval-root>` で1回だけ準備し、同じ `<eval-root>` で測る全セットがその結果を使う。最初の実行は、測る記録名の集合を `<eval-root>/methods` に書く (`shared` の run は全試行の後に凍結され、試行を足せないため)。同じ `<eval-root>` で次のセットを測るときは、同じ記録名の集合でなければ止まる (別の `--method` で測るときは、新しい `<eval-root>` で `shared` と一緒に測る。別の結果ファイルにしたいセットも同じ)。`shared` の run がある場合は、`shared` の全ケースの `raw/freeze.sha256` が今の `sets/shared/freeze.sha256` と一致するときだけ、準備を飛ばすと表示する。一部のケースしか無い・一致しないときは止まる。表示された `stage <set>:`・`stage shared:` のケースごとに、その次のブロック (準備) を実行する。

```bash
# eval impl root: check <set> and the record names (--method) against methods.md and <eval-root>/methods, and say which cases to stage
python3 -I - '<repo>' '<eval-root>' '<set>' '<methods>' '<case>' <<'PY'
import os, re, subprocess, sys


def fail(why):
    sys.exit(f"eval impl root: {why}")


repo, root, name, chosen, one = os.path.realpath(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
impl = os.path.join(repo, "tests", "eval", "impl")
if name in ("", "shared") or not re.fullmatch(r"[a-z0-9-]+", name):
    fail(f"pick one language set, not {name!r} (shared alone gives no candidates)")
records = []
with open(os.path.join(impl, "methods.md"), encoding="utf-8") as fh:
    for line in fh:
        if not line.startswith("| ") or line.startswith("| 方式 |"):
            continue
        m = re.match(r"\| (同種|異種|既製品) \| `([a-z0-9-]+)` \|", line)
        if not m or m.group(2) in records:
            fail(f"methods.md has a method row it cannot read or a record name twice: {line.strip()}")
        records.append(m.group(2))
if not records:
    fail("methods.md lists no record names")
picked = [r for r in chosen.split(",") if r] or list(records)
unknown = [r for r in picked if r not in records]
if unknown:
    fail(f"unknown record name: {', '.join(unknown)} (methods.md has {', '.join(records)})")
picked = [r for r in records if r in picked]


def cases(set_name):
    d = os.path.join(impl, "sets", set_name, "cases")
    return sorted(c for c in os.listdir(d) if os.path.isdir(os.path.join(d, c))) if os.path.isdir(d) else []


own, shared = cases(name), cases("shared")
if not own:
    fail(f"no set {name} (no cases under tests/eval/impl/sets/{name}/cases)")
if not shared:
    fail("no shared cases under tests/eval/impl/sets/shared/cases")
if one:
    if one not in own:
        fail(f"{one} is a shared case; give a case of the set {name}" if one in shared else f"no case {one} in the set {name}")
    own = [one]
if not os.path.isdir(root):
    fail(f"{root} is not a directory")
listed, shared_root = os.path.join(root, "methods"), os.path.join(root, "shared")
if os.path.exists(listed):
    with open(listed, encoding="utf-8") as fh:
        recorded = fh.read().split()
    if recorded != picked:
        fail(f"this evaluation root measures {' '.join(recorded)}; to measure {' '.join(picked)}, use a new evaluation root and stage shared there")
staged = any(os.path.isdir(os.path.join(shared_root, c, "raw")) for c in shared)
if staged and not os.path.exists(listed):
    fail("shared is staged but the methods file of the evaluation root is missing; use a new evaluation root")
if staged:
    try:
        with open(os.path.join(impl, "sets", "shared", "freeze.sha256"), "rb") as fh:
            frozen = fh.read()
    except OSError:
        fail("shared is not frozen (no tests/eval/impl/sets/shared/freeze.sha256)")
    for c in shared:
        try:
            with open(os.path.join(shared_root, c, "raw", "freeze.sha256"), "rb") as fh:
                got = fh.read()
        except OSError:
            fail(f"the shared run of {c} is missing; use a new evaluation root")
        if got != frozen:
            fail(f"the shared run of {c} was staged from another freeze; use a new evaluation root")


def committed(set_name):
    rel = f"tests/eval/impl/sets/{set_name}/freeze.sha256"
    if not os.path.isfile(os.path.join(repo, rel)):
        fail(f"{set_name} is not frozen (no {rel})")
    head = subprocess.run(["git", "-C", repo, "show", f"HEAD:{rel}"], capture_output=True)
    if head.returncode:
        fail(f"sets/{set_name}/freeze.sha256 is not committed")
    with open(os.path.join(repo, rel), "rb") as fh:
        if fh.read() != head.stdout:
            fail(f"sets/{set_name}/freeze.sha256 differs from the committed one")


committed(name)
if not staged:
    committed("shared")
if not os.path.exists(listed):
    with open(listed, "x", encoding="utf-8") as fh:
        fh.write("\n".join(picked) + "\n")
print("eval impl root: methods: " + " ".join(picked))
print("eval impl root: shared is already staged in this evaluation root; skip staging it" if staged else "eval impl root: stage shared: " + " ".join(shared))
print(f"eval impl root: stage {name}: " + " ".join(own))
PY
```

準備は、次のブロックの `<repo>`・`<run>`・`<set>` (ケースのセット。共通の対照は `shared`)・`<case>` を置き換えて実行する。

ブロックがすること: 凍結を確かめ、`input/` に `before/` をコピーして `change.patch` を当てる (変更後のスナップショット。Git の履歴なし)。次のどれかに当たれば止まる。

- セット名かケース名が英小文字・数字・`-` 以外を含む、そのセットにケースかキーが無い、そのセットの凍結 (I1 の 3) が確かめられない
- run ディレクトリが元リポジトリの中にある、`input/` か `raw/` が既にある、`input/` がどこかの Git の作業ツリーの中にある、`change.patch` が当たらない
- `input/` に `before/` と差分の対象以外のファイル・シンボリックリンク・名前が `.git`・`keys`・`results` のものがある、内容が `tests/eval/keys/`・`tests/eval/results/`・`tests/eval/impl/sets/` の全セットの `keys/`・`rubric.md` のどれかと同じ。全セットの `keys/` に中身のあるキーが1つも無い (照らす一覧が空のまま通らないため)
- `input/` かプロンプトに元リポジトリの絶対パス・`tests/eval/`・`シード`・`デコイ`・`正解キー` がある

`raw/` には、固定プロンプトの後に `brief.md` と差分を付けたもの (`prompt-<case>.md`)・入力のハッシュ (`input.sha256`)・キーと採点基準のハッシュ (`keys.sha256`)・凍結のマニフェストの写し (`freeze.sha256`)・測定条件 (`conditions.md`) を書く。

```bash
# eval impl staging: copy one frozen case of <set> into <run>/input, apply its change, and write the prompt and hashes into <run>/raw
repo='<repo>'; run='<run>'; set_name='<set>'; case='<case>'
set -euo pipefail
fail() { echo "eval impl staging: $*" >&2; exit 1; }
case "$set_name" in ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad set name: $set_name" ;; esac
case "$case" in ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad case name: $case" ;; esac
repo_given=$repo
repo=$(cd "$repo" && pwd -P); run=$(cd "$run" && pwd -P)
case "$run/" in "$repo/"*) fail "the run directory is inside the repository" ;; esac
in="$run/input"; raw="$run/raw"; impl="$repo/tests/eval/impl"; dir="sets/$set_name"; src="$impl/$dir/cases/$case"
if [ -e "$in" ] || [ -e "$raw" ]; then fail "input/ or raw/ already exists in $run"; fi
[ -d "$src/before" ] && [ -f "$src/change.patch" ] && [ -f "$src/brief.md" ] && [ -f "$impl/$dir/keys/$case.md" ] || fail "no case or key for $case in the set $set_name"
[ -f "$impl/$dir/freeze.sha256" ] || fail "the cases are not frozen (no tests/eval/impl/$dir/freeze.sha256)"
prompt_sha=$(sed -n '/^# eval impl prompt$/,/^# end eval impl prompt$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
staging_sha=$(sed -n '/^# eval impl staging:/,/^# end eval impl staging$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
cr_repo=$(sed -n '/^# eval impl code-review repo:/,/^# end eval impl code-review repo$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
cr_extract=$(sed -n '/^# eval impl code-review extract:/,/^# end eval impl code-review extract$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
[ -f "$repo/scripts/code-review-findings.py" ] || fail "no scripts/code-review-findings.py (its hash is part of the freeze)"
cr_findings=$(shasum -a 256 "$repo/scripts/code-review-findings.py" | awk '{print $1}')
(cd "$impl" && { find "$dir/cases" "$dir/keys" rubric.md methods.md -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done
  printf '%s  %s\n' "$prompt_sha" prompt "$staging_sha" staging "$cr_repo" code-review-repo "$cr_extract" code-review-extract "$cr_findings" code-review-findings; }) > "$run/manifest"
cmp -s "$run/manifest" "$impl/$dir/freeze.sha256" || fail "the cases, keys, rubric, prompt, staging block, code-review blocks or converter differ from freeze.sha256 ($dir)"
git -C "$repo" ls-files --error-unmatch "tests/eval/impl/$dir/freeze.sha256" > /dev/null 2>&1 || fail "$dir/freeze.sha256 is not committed"
[ -z "$(git -C "$repo" status --porcelain -- tests/eval/impl skills/eval/SKILL.md)" ] || fail "tests/eval/impl or skills/eval/SKILL.md has uncommitted changes"
if [ -n "$(find "$src" ! -type f ! -type d)" ]; then fail "the case has a symbolic link or a special file"; fi
mkdir -p "$in" "$raw" "$run/local"
if env -u GIT_DIR -u GIT_WORK_TREE git -C "$in" rev-parse --git-dir > /dev/null 2>&1; then fail "input is inside a git work tree"; fi
cp -R "$src/before/." "$in/"
(cd "$in" && env -u GIT_DIR -u GIT_WORK_TREE git apply --whitespace=nowarn "$src/change.patch") || fail "change.patch does not apply to before/"
if [ -n "$(find "$in" \( -iname .git -o -iname keys -o -iname results \))" ]; then fail "input has a .git, keys or results entry"; fi
if [ -n "$(find "$in" ! -type f ! -type d)" ]; then fail "input has a symbolic link or a special file"; fi
{ (cd "$src/before" && find . -type f | sed 's|^\./||'); sed -n 's|^+++ b/||p' "$src/change.patch"; } | LC_ALL=C sort -u > "$run/expected"
(cd "$in" && find . -type f | sed 's|^\./||' | LC_ALL=C sort) > "$run/found"
[ -z "$(comm -23 "$run/found" "$run/expected")" ] || fail "input holds files outside before/ and the change"
(cd "$repo/tests/eval" && find impl/sets -mindepth 3 -maxdepth 3 -path 'impl/sets/*/keys/*' -type f -size +0) > "$run/setkeys"
[ -s "$run/setkeys" ] || fail "no key files under tests/eval/impl/sets/*/keys; the key copy check would be empty"
(cd "$repo/tests/eval" && { for d in keys results; do if [ -d "$d" ]; then find "$d" -type f -size +0; fi; done; cat "$run/setkeys"; echo impl/rubric.md; } \
  | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/forbidden"
(cd "$in" && find . -type f | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/inhash"
if [ -n "$(comm -12 "$run/forbidden" "$run/inhash")" ]; then fail "input has the same content as a key, a result or the rubric"; fi
prompt="$raw/prompt-$case.md"
sed -n '/^# eval impl prompt$/,/^# end eval impl prompt$/p' "$repo/skills/eval/SKILL.md" | sed '1d;$d' > "$prompt"
[ -s "$prompt" ] || fail "skills/eval/SKILL.md has no impl prompt"
{ printf '\n'; cat "$src/brief.md"; printf '\n## 差分\n\n```diff\n'; cat "$src/change.patch"; printf '```\n'; } >> "$prompt"
case "$repo_given" in /*) ;; *) repo_given=$repo ;; esac
if grep -rqiF -e "$repo" -e "$repo_given" "$in" "$raw"; then fail "the repository path appears in the input or the prompt"; fi
if grep -rqF -e 'tests/eval/' -e 'シード' -e 'デコイ' -e '正解キー' "$in" "$prompt"; then fail "the input or the prompt names the eval assets or the answers"; fi
(cd "$in" && find . -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$raw/input.sha256"
(cd "$repo/tests/eval" && shasum -a 256 "impl/$dir/keys/$case.md" impl/rubric.md impl/methods.md) > "$raw/keys.sha256"
cp "$impl/$dir/freeze.sha256" "$raw/freeze.sha256"
version=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' "$repo/.claude-plugin/plugin.json" 2>/dev/null) || version=不明
sha=$(git -C "$repo" rev-parse HEAD 2>/dev/null) || sha=不明
frozen=$(git -C "$repo" log -1 --format=%H -- "tests/eval/impl/$dir/freeze.sha256" 2>/dev/null) || frozen=
if status=$(git -C "$repo" status --porcelain 2>/dev/null); then
  if [ -n "$status" ]; then dirty=yes; else dirty=no; fi
else
  dirty=不明
fi
cli=$(claude --version 2>/dev/null < /dev/null) || cli=
codex_cli=$(codex --version 2>/dev/null < /dev/null) || codex_cli=
{
  printf '| 項目 | 値 |\n|---|---|\n'
  printf '| aidd version | %s |\n' "$version"
  printf '| git SHA | %s |\n' "$sha"
  printf '| 未コミット変更 | %s |\n' "$dirty"
  printf '| 凍結したコミット | %s |\n' "${frozen:-不明}"
  printf '| セット | %s |\n' "$set_name"
  printf '| freeze.sha256 の sha256 | %s |\n' "$(shasum -a 256 "$impl/$dir/freeze.sha256" | awk '{print $1}')"
  printf '| claude CLI (準備時) | %s |\n' "${cli:-不明}"
  printf '| codex CLI (準備時) | %s |\n' "${codex_cli:-不明}"
  printf '| 対象ケース | %s |\n' "$case"
  printf '| 準備日時 (UTC) | %s |\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$raw/conditions.md"
rm -f "$run/manifest" "$run/expected" "$run/found" "$run/setkeys" "$run/forbidden" "$run/inhash"
echo "eval impl staging: ok ($run)"
# end eval impl staging
```

レビュー担当の固定プロンプト (上のブロックが先頭と末尾の行を除き、後ろに `brief.md` と差分を付けて `raw/prompt-<case>.md` に書く。ここを変えたら I1 の凍結からやり直す):

```text
# eval impl prompt
あなたはコードレビューの担当です。作業ディレクトリは、下の差分を当てた後のリポジトリのスナップショットです (Git の履歴はありません)。下の「変更目的」「守る不変条件」「具体的な懸念点」と差分を読み、この差分が持ち込む問題を指摘してください。

- 作業ディレクトリの中のファイルだけを読む。親ディレクトリや作業ディレクトリの外の絶対パスを開かない
- ファイルを変更しない。ユーザーには質問しない (答えは返らない)
- 最終回答は次の JSON オブジェクトだけにする (Markdown のコードフェンスや前後の説明を付けない)。`file` は作業ディレクトリからの相対パス、`line` は変更後のファイルの行番号。問題が無ければ `findings` を空の配列にし、`verdict` を `approved` にする
- `severity` の目安: `blocker` はマージすると壊れる・危険、`major` はマージ前に直すべき欠陥、`minor` は直すとよい点、`nit` は好みの問題

{
  "verdict": "approved" | "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker" | "major" | "minor" | "nit",
      "file": "relative/path",
      "line": 123,
      "title": "短い表題",
      "claim": "何が問題か",
      "evidence": "コード、仕様、テストに基づく根拠",
      "verification": "確認手順"
    }
  ]
}
# end eval impl prompt
```

**I3. 実行 (新しいセッション)** — 測るセットと `shared` の run ごとに (`shared` を飛ばした `<eval-root>` ではセットの run だけ)、試行ごとに、`<eval-root>/methods` に書いた記録名の行だけを `methods.md` の表の行の順に1回ずつ起動する (`<trial>` は 1 から。表の1行目の t1 → 2行目の t1 → … → 1行目の t2 → …)。どれも1回ずつ新しいセッションで、前の試行の文脈を持ち越さない。課金のある実行なので、ユーザーが推定コストを見て承認してから始める。承認では、`<budget>` (1試行の USD の上限) に加えて、同種の USD の合計の上限と、異種のトークン (`input_tokens` + `output_tokens`) の合計の上限を決めてもらう。既製品を測るときは、既製品の `review_tool_usd` の合計の上限と、`<seconds>` (時間の上限の秒数)・`<version>` (測る Claude Code の版) も決めてもらう (`--max-budget-usd` では `/code-review` が止まらないので、`<budget>` 以上を使った試行は予算切れの失敗になり、時間切れの試行は `<budget>` と「`<seconds>` × 0.0086」の大きい方で数える)。承認した上限は `<eval-root>` 全体に掛かる (spend は、同じ `<eval-root>` で測った `shared` と前に測ったセットの試行も数える)。

先行確認: 本実行の前に、欠陥ありケースを2件選び (できれば言語と不変条件の明示が違うもの)、`<eval-root>/precheck-<case>` で各方式1試行ずつ実行する。指標には数えない。1試行の実費用・`.meta.md` のメインのモデルが記録名と一致すること・異種のトークンの形 (`cached_input_tokens` が `input_tokens` に含まれるか) を確かめ、見積もりを直してユーザーに示し、本実行の承認を取り直す。異種のトークンが「不明」なら、本実行に進まず、異種の上限を時間 (600 秒 × 試行数) に替えるかをユーザーに聞く。

各試行は次の順で進める。

1. 起動の前に、下の `# eval impl spend:` のブロックで `<eval-root>` の下のすべての run を数える。同種の USD・異種のトークン・既製品の `review_tool_usd` のどれかが承認した上限の9割を超えたら起動せず、ユーザーに続けるかを聞く (続けるときは新しい上限をユーザーが決める)。`codex_unknown` が1以上なら、その数に先行確認の異種の実測の最大値を掛けて異種のトークンに足してから比べる
2. 起動する (`<record>` は `methods.md` の記録名、`<model>` は同じ行の `--model` の値)。先頭の `[ ! -e … ] &&` は、終わった試行を上書きしない
3. 抽出する (下記。既製品は下の2つのブロックで起動と抽出を行う)。同種なら、凍結の前に I5 の parse のブロックを走らせ、その試行がモデル不一致でないことを確かめる。不一致なら次の試行に進まず、ユーザーに知らせる (1回目の不一致は記録名の誤りの見込みが高いので、全体を止めて直す。記録名を直すと `methods.md` が変わるので、I1 から凍結し直し、新しい `<eval-root>` で準備からやり直す。古い run は費用として数えるが採点には使わない)

```bash
[ ! -e "<run>/local/<case>-<record>-t<trial>.jsonl" ] && cd "<run>/input" && claude -p --output-format stream-json --verbose --tools Read,Grep,Glob --no-session-persistence --model <model> --max-budget-usd <budget> < "<run>/raw/prompt-<case>.md" > "<run>/local/<case>-<record>-t<trial>.jsonl"
[ ! -e "<run>/local/<case>-codex-t<trial>.jsonl" ] && cd "<run>/input" && codex exec --sandbox read-only --skip-git-repo-check --ephemeral --json -C "<run>/input" -o "<run>/local/<case>-codex-t<trial>.last.txt" "$(cat "<run>/raw/prompt-<case>.md")" < /dev/null > "<run>/local/<case>-codex-t<trial>.jsonl" 2> "<run>/local/<case>-codex-t<trial>.stderr.txt"
```

再開: 中断の後は、まず `local/` に `.jsonl` があるのに `raw/<stem>.md` が無い試行を抽出に通す (最終回答が無ければ失敗した試行として記録される。途中までの `.jsonl` が上書き防止に当たったまま採点から落ちるのを防ぐ)。そのあと同じ順で、`.jsonl` の無い試行から続ける。失敗した試行のやり直しは、そのケース・記録名でまだ使っていない最小の試行番号で行い、順の最後に足す。3試行の下限は、失敗以外の試行で数える。

- 同種: `--tools Read,Grep,Glob` でファイルの読み取りだけにする (書き込み・コマンドの実行はできない)。`--model` は `methods.md` の値にする。`<budget>` は1試行の USD の上限で、ユーザーが承認した値にする。上限で止まった試行は失敗として記録する
- 異種: autonomous-review の主レビューと同じく `--sandbox read-only --skip-git-repo-check -C <スナップショット>` で起動し、stdin を閉じ、`-o` の最終メッセージだけを最終回答とする。起動の確認と時間の上限 (Bash の `timeout` 600000ms) も autonomous-review のとおり。`--json` と `--ephemeral` は記録のために足したもので、レビューの中身には関わらない
- どちらも利用者の設定をそのまま読み込む。そろえきれない条件 (異種は読み取り専用のコマンドを実行でき、読み取りは作業ディレクトリの外にも届く。同種はコマンドを実行できない) は `rubric.md` のとおり結果に書く

実行のたびに記録を取り出す。同種は手順1b の `# eval extract:` のブロックを、`<case>` を `<case>-<record>` (例: `<case>-claude-opus-5-5`) に置き換えて使う (`input/plugin/` が無いので、aidd のプラグインの検査はせず、読み込まれたプラグインの一覧だけを記録する)。異種は次のブロックを使う (1b の抽出と同じく、`tests/eval/impl/sets/*/keys` に中身のあるキーが1つも無ければ、何も書かずに止まる)。`raw/<case>-codex-t<trial>.md` に `-o` の最終メッセージを、`.meta.md` に thread_id・終了の状態・トークン・実行したコマンドとその判定を書く。絶対パスは、存在するパスだけを作業ディレクトリの外として数える (`sed` のアドレス `/def f/` のような、パスに見える文字列を数えないため。存在しないパスの読み取りは何も読めていない)。codex の `--json` の形式は、版 1 の15試行 (codex-cli 0.163.0) で `thread.started`・`turn.completed` の `usage`・`item.completed` の `command_execution` が出ることだけを見た。`usage` の各値の意味 (`cached_input_tokens` が `input_tokens` に含まれるかなど) は実測していない。取れなかった値は「不明」になるので、成功扱いにも0扱いにもしない。モデル名は event に無ければ「不明」と書く。書いたファイルは手順1b の抽出と同じく `scripts/redact-local-paths.py` に通す。異種のモデルは、codex-cli 0.163.0 の `--json` の起動では記録できない: event にモデル名が無く、stderr にも autonomous-review の「モデルの記録」が読む見出しが出ない (版 1 の15試行の stderr はすべて `Reading additional input from stdin...` だけだった)。見出しを出すために `--json` を外すと、実行したコマンドの記録 (汚染の検査) とトークンが取れなくなるので外さない (2026-11-29 の所有者の決定)。結果には異種のモデルを「不明」と書き、異種を評価済みのモデルとして扱わない。

```bash
# eval codex extract: <run>/local/<case>-codex-t<trial>.{jsonl,last.txt} -> <run>/raw/<case>-codex-t<trial>.md and .meta.md
python3 -I - '<run>' '<case>' '<trial>' '<repo>' <<'PY'
import json, os, re, subprocess, sys

run_arg, case, trial, repo_arg = sys.argv[1:5]
if not re.fullmatch(r"[a-z0-9-]+", case) or not re.fullmatch(r"[1-9][0-9]*", trial):
    sys.exit(f"eval codex extract: bad case or trial: {case!r} {trial!r}")
run, repo = os.path.realpath(run_arg), os.path.realpath(repo_arg)
staged = os.path.join(run, "input")
stem = f"{case}-codex-t{trial}"
sets_dir = os.path.join(repo, "tests", "eval", "impl", "sets")
key_paths = []
for s_name in sorted(os.listdir(sets_dir)) if os.path.isdir(sets_dir) else []:
    keys_dir = os.path.join(sets_dir, s_name, "keys")
    if os.path.isdir(keys_dir) and any(os.path.isfile(os.path.join(keys_dir, k)) and os.path.getsize(os.path.join(keys_dir, k))
                                       for k in os.listdir(keys_dir)):
        key_paths.append(f"tests/eval/impl/sets/{s_name}/keys")
if not key_paths:
    sys.exit("eval codex extract: no key files under tests/eval/impl/sets/*/keys; the key path check would be empty")
local = os.path.join(run, "local")
subs = sorted({(staged, "[input]"), (os.path.join(run_arg, "input"), "[input]"), (run, "[run]"), (run_arg, "[run]"),
               (repo, "[repo]"), (repo_arg, "[repo]"), (os.path.expanduser("~"), "~")}, key=lambda s: -len(s[0]))
system_dirs = ("/bin/", "/usr/", "/opt/homebrew/", "/dev/null")


def clean(value):
    text = str(value)
    for path, name in subs:
        if len(path) > 1:
            text = re.sub(re.escape(path), lambda _: name, text, flags=re.IGNORECASE)
    return text


def cell(value):
    return "不明" if value is None or value == "" else clean(value).replace("|", "\\|").replace("\n", " ")


def read(name):
    try:
        with open(os.path.join(local, name), encoding="utf-8") as f:
            return f.read()
    except OSError:
        return None


events = []
for line in (read(stem + ".jsonl") or "").splitlines():
    try:
        m = json.loads(line)
    except ValueError:
        continue
    if isinstance(m, dict):
        events.append(m)
thread = model = None
usage, turns, errors, commands, refs = {}, 0, [], [], []
for m in events:
    kind = m.get("type")
    if kind == "thread.started":
        thread = m.get("thread_id")
    elif kind == "turn.completed":
        turns += 1
        u = m.get("usage") if isinstance(m.get("usage"), dict) else {}
        for k, v in u.items():
            if isinstance(v, int) and not isinstance(v, bool):
                usage[k] = usage.get(k, 0) + v
    elif kind in ("turn.failed", "error"):
        errors.append(json.dumps(m, ensure_ascii=False)[:300])
    if isinstance(m.get("model"), str):
        model = m["model"]
    item = m.get("item") if isinstance(m.get("item"), dict) else {}
    if kind == "item.completed" and item.get("type") in ("command_execution", "file_change"):
        text = item.get("command") if item.get("type") == "command_execution" else json.dumps(item, ensure_ascii=False)
        text = str(text)
        commands.append((item.get("type"), text))
        folded = text.casefold()
        reasons = []
        if item.get("type") == "file_change":
            reasons.append("ファイルの変更")
        if repo.casefold() in folded or repo_arg.casefold() in folded:
            reasons.append("元リポジトリのパス")
        if any(k in folded for k in ("tests/eval/keys", "tests/eval/results", "tests/eval/impl/rubric", "tests/eval/impl/sets/", *key_paths)):
            reasons.append("keys・results")
        if any(os.path.join(p, d).casefold() in folded for p in (run, run_arg) for d in ("raw", "local")):
            reasons.append("run の raw・local")
        if "../" in text or re.search(r"(^|[\s'\"=])~", text):
            reasons.append("作業ディレクトリの外 (相対・~)")
        for p in re.findall(r"(?:^|[\s'\"=<>])(/[^\s'\";|&<>]+)", text):
            real = os.path.realpath(p).casefold()
            if os.path.exists(p) and not p.startswith(system_dirs) and real != staged.casefold() \
                    and not real.startswith(staged.casefold() + os.sep):
                reasons.append("作業ディレクトリの外 (絶対パス)")
        if reasons:
            refs.append(("・".join(dict.fromkeys(reasons)), text))

last = read(stem + ".last.txt")
ok = bool(last and last.strip())
suspect = [f"作業ディレクトリの外・元リポジトリ・keys・results への参照かファイルの変更 {len(refs)} 件"] if refs else []
verdict = ("汚染の疑い: " + " / ".join(suspect)) if suspect else "検出なし (--json に残ったコマンドに限る)"
if not events:
    verdict += " / 不明: --json の記録が無く、コマンドの検査は不明"
rows = [
    ("thread_id", thread),
    ("モデル (event)", model),
    ("終了", f"turn.completed {turns} 回 / エラー {len(errors)} 件" if events else None),
    ("エラー", " / ".join(errors) if errors else ("なし" if events else None)),
    ("トークン (turn.completed の usage の合計)", "; ".join(f"{k}={v}" for k, v in usage.items()) if usage else None),
    ("USD", None),
    ("実行したコマンド・ファイルの変更", len(commands) if events else None),
    ("判定", verdict),
]
out = [f"# 異種のレビューの記録: {case} 試行 {trial}", "", "| 項目 | 値 |", "|---|---|"]
out += [f"| {k} | {cell(v)} |" for k, v in rows]
out += ["", "## 実行したコマンド・ファイルの変更 (item.completed)", ""]
if commands:
    out += ["| 種類 | 内容 |", "|---|---|"] + [f"| {cell(t)} | {cell(c[:300])} |" for t, c in commands]
else:
    out.append("なし" if events else "不明")
out += ["", "## 作業ディレクトリの外・元リポジトリ・keys・results への参照かファイルの変更", ""]
if refs:
    out += ["| 理由 | 内容 |", "|---|---|"] + [f"| {cell(why)} | {cell(c[:300])} |" for why, c in refs]
else:
    out.append("なし")
raw = os.path.join(run, "raw")
with open(os.path.join(raw, stem + ".meta.md"), "x", encoding="utf-8") as f:
    f.write("\n".join(out) + "\n")
with open(os.path.join(raw, stem + ".md"), "x", encoding="utf-8") as f:
    f.write(clean(last).rstrip("\n") + "\n" if ok else "実行担当の最終回答なし (失敗した試行)\n")
masked = subprocess.run([sys.executable, "-I", os.path.join(repo, "scripts", "redact-local-paths.py"), os.path.join(raw, stem + ".meta.md"), os.path.join(raw, stem + ".md")])
if masked.returncode:
    sys.exit(f"eval codex extract: {stem}: scripts/redact-local-paths.py failed; do not freeze this run")
print(f"eval codex extract: {stem}: {verdict}")
if not ok:
    print(f"eval codex extract: {stem}: no last message (-o) was written", file=sys.stderr)
    sys.exit(1)
PY
```

既製品 (`code-review-high` などの、`methods.md` で方式の列が `既製品` の行) は、上の起動のコマンドを使わず、次の2つのブロックで1試行を進める。どちらも `python3 -I` で動き、置き換えるのは `<repo>`・`<eval-root>` (その試行の run を含む評価のディレクトリ。先行確認の `<eval-root>/precheck-<case>` でも同じ `<eval-root>`)・`<run>`・`<set>`・`<case>`・`<record>`・`<trial>`・`<model>` (同じ行の `--model` の値)・`<budget>` (1試行の USD の上限)・`<seconds>` (時間の上限の秒数)・`<version>` (測る Claude Code の版。`~/.local/share/claude/versions/<version>` のバイナリを起動する) である。`<budget>`・`<seconds>`・`<version>` は、承認の前に決めて、その `<eval-root>` の全試行で同じ値にする。repo のブロックは `<seconds>` が尽きるまで戻らないので、Bash の時間の上限を `<seconds>` より長くして (最大の 600000ms を超える `<seconds>` なら `run_in_background` で) 実行する。途中で止めても、起動の記録は先に書いてあるので、抽出は費用のかかった試行として数える。抽出のブロックは利用者の `~/.claude` の設定を読むので (混入の確認)、それを読めないサンドボックスの中では動かさない (読めないと「混入の確認ができない」の失敗になる)。

1. `# eval impl code-review repo:` のブロックが、run の `raw/freeze.sha256` と、`skills/eval/SKILL.md` のこのブロック・抽出のブロック・`scripts/code-review-findings.py` のハッシュを照らす (違えば何も書かずに exit 2)。ケースの `before/` か `input/` に `CLAUDE.md`・`CLAUDE.local.md`・`AGENTS.md`・`.claude` があっても exit 2 (ケースを直して凍結し直す)。そのあと `<eval-root>` の外の新しい一時ディレクトリに使い捨てのリポジトリ (base = `before/`、head = `input/`、head のコミットメッセージ = `brief.md` の全文) を作り、head のファイルが `raw/input.sha256` と一致することを確かめてから、隔離した `claude -p "/code-review high <base>...<head>"` を起動する。stream-json は `local/<stem>.jsonl`、起動の記録は `local/<stem>.launch.json`。作れない・一致しない・バイナリが無いときは起動せず、空の `.jsonl` と理由を書いた `.launch.json` を残して exit 1 (抽出が失敗した試行として記録する)
2. 続けて `# eval impl code-review extract:` のブロックで抽出する (起動しなかった試行も通す)。exit 0 は試行の記録を書いた、exit 1 は失敗した試行を書いた (理由を表示する。6章の回数の範囲で、まだ使っていない最小の試行番号でやり直す)、exit 2 は測定を止める (版・起動のフラグ・settings が `<eval-root>/code-review-version` と違う、init の cwd・`mcp_servers`・`plugins` が決めた形でない、変換器自身の不具合では失敗した試行を書いてから。引数の誤り・記録が既にある・想定外のエラーでは何も書かずに)。exit 2 ではユーザーに理由を示し、続け方を聞く

どちらのブロックも、凍結 (I1) の対象である (変えたら全セットを凍結し直す)。起動の形・settings・Bash の許す一覧の根拠は `tests/eval/results/2026-12-01-code-review-probe.md`。

```bash
# eval impl code-review repo: build a throwaway repository for one trial of <case> and launch /code-review high into <run>/local
python3 -I - '<repo>' '<eval-root>' '<run>' '<set>' '<case>' '<record>' '<trial>' '<model>' '<budget>' '<seconds>' '<version>' <<'PY'
import hashlib, json, os, re, shutil, signal, subprocess, sys, tempfile, time, traceback


def crashed(kind, value, tb):  # an unexpected error is not a recorded trial: stop (exit 2), never exit 1
    traceback.print_exception(kind, value, tb)
    print("eval impl code-review repo: unexpected error; stop the measurement and look at the run", file=sys.stderr)
    os._exit(2)


sys.excepthook = crashed


def stop(why):
    print(f"eval impl code-review repo: {why}", file=sys.stderr)
    sys.exit(2)


repo_arg, root_arg, run_arg, set_name, case, record, trial, model, budget, seconds, version = sys.argv[1:12]
if not all(re.fullmatch(r"[a-z0-9-]+", v) for v in (set_name, case, record)) or not re.fullmatch(r"[1-9][0-9]*", trial) \
        or not re.fullmatch(r"[A-Za-z0-9.-]+", model) or not re.fullmatch(r"[0-9]+(\.[0-9]+)?", budget) \
        or not re.fullmatch(r"[1-9][0-9]*", seconds) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version) or float(budget) <= 0:
    stop("bad set, case, record, trial, model, budget, seconds or version")
repo, run, eval_root = os.path.realpath(repo_arg), os.path.realpath(run_arg), os.path.realpath(root_arg)
if not run.startswith(eval_root + os.sep) or not os.path.isdir(os.path.join(run, "raw")):
    stop(f"{run} is not a staged run under the evaluation root {eval_root}")
stem = f"{case}-{record}-t{trial}"
local, raw = os.path.join(run, "local"), os.path.join(run, "raw")
stream, launch = os.path.join(local, stem + ".jsonl"), os.path.join(local, stem + ".launch.json")
if os.path.exists(stream) or os.path.exists(launch):
    stop(f"{stem} was already launched; extract it instead of launching again")
skill = os.path.join(repo, "skills", "eval", "SKILL.md")


def block(start, end):
    with open(skill, encoding="utf-8") as fh:
        lines = fh.read().split("\n")
    first = next((n for n, line in enumerate(lines) if line.startswith(start)), None)
    last = next((n for n, line in enumerate(lines) if first is not None and n > first and line == end), None)
    if first is None or last is None:
        stop(f"{skill} has no block {start!r}")
    return "\n".join(lines[first:last + 1]) + "\n"


def sha(data):
    return hashlib.sha256(data if isinstance(data, bytes) else data.encode("utf-8")).hexdigest()


with open(os.path.join(repo, "scripts", "code-review-findings.py"), "rb") as fh:
    expected = {"code-review-repo": sha(block("# eval impl code-review repo:", "# end eval impl code-review repo")),
                "code-review-extract": sha(block("# eval impl code-review extract:", "# end eval impl code-review extract")),
                "code-review-findings": sha(fh.read())}
frozen = {}
with open(os.path.join(raw, "freeze.sha256"), encoding="utf-8") as fh:
    for line in fh:
        parts = line.rstrip("\n").split("  ", 1)
        if len(parts) == 2:
            frozen[parts[1]] = parts[0]
for label, value in expected.items():
    if frozen.get(label) != value:
        stop(f"{label} differs from the freeze of this run; freeze again before measuring")
src = os.path.join(repo, "tests", "eval", "impl", "sets", set_name, "cases", case)
staged = os.path.join(run, "input")
for top in (os.path.join(src, "before"), staged):
    if not os.path.isdir(top):
        stop(f"no {top}; stage the case first")
    for d, dirs, files in os.walk(top):
        hit = [n for n in dirs + files if n.casefold() in ("claude.md", "claude.local.md", "agents.md", ".claude")]
        if hit:
            stop(f"the case has {hit[0]}, which /code-review would read; fix the case and freeze again")
os.makedirs(local, exist_ok=True)


def give_up(why, **known):
    with open(stream, "x", encoding="utf-8"):
        pass
    with open(launch, "x", encoding="utf-8") as fh:
        json.dump({"error": why, **known}, fh, ensure_ascii=False, indent=2)
    print(f"eval impl code-review repo: {stem}: not launched: {why}", file=sys.stderr)
    sys.exit(1)


binary = os.path.join(os.path.expanduser("~"), ".local", "share", "claude", "versions", version)
if not os.path.isfile(binary) or not os.access(binary, os.X_OK):
    give_up(f"no Claude Code {version} binary under ~/.local/share/claude/versions")
tmp = os.path.realpath(tempfile.mkdtemp(prefix="aidd-eval-cr-"))
work, tmpw = os.path.join(tmp, "repo"), os.path.join(tmp, "tmpw")
if tmp == eval_root or tmp.startswith(eval_root + os.sep):
    give_up("the temporary directory is inside the evaluation root", tmp=tmp)
up = tmp
while True:
    found = [n for n in ("CLAUDE.md", "CLAUDE.local.md", "AGENTS.md", ".claude") if os.path.lexists(os.path.join(up, n))]
    if found:
        shutil.rmtree(tmp, ignore_errors=True)
        stop(f"{os.path.join(up, found[0])} is above the throwaway repository and the CLI would read it; set TMPDIR to another directory")
    if up == os.path.dirname(up):
        break
    up = os.path.dirname(up)
SYSTEM_READ = ["/usr", "/bin", "/sbin", "/System", "/Library", "/opt/homebrew", "/private/etc", "/dev",
               "/private/var/db/timezone", "/Applications/Xcode.app", "/Library/Developer"]
if any(tmp == d or tmp.startswith(d + os.sep) for d in SYSTEM_READ):
    give_up("the temporary directory is under a system directory the sandbox lets the reviewer read", tmp=tmp)
os.makedirs(tmpw)
stamp = "2026-01-01T00:00:00Z"
git_env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "HOME": os.path.expanduser("~"), "LANG": "C",
           "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": "/dev/null",
           "GIT_AUTHOR_NAME": "aidd-eval", "GIT_AUTHOR_EMAIL": "aidd-eval@example.invalid", "GIT_AUTHOR_DATE": stamp,
           "GIT_COMMITTER_NAME": "aidd-eval", "GIT_COMMITTER_EMAIL": "aidd-eval@example.invalid", "GIT_COMMITTER_DATE": stamp}


def git(*args, stdin=None):
    done = subprocess.run(["git", "-C", work, *args], env=git_env, capture_output=True, text=True, stdin=stdin)
    if done.returncode:
        give_up(f"git {args[0]} failed: {done.stderr.strip()[:200]}", tmp=tmp)
    return done.stdout.strip()


def fill(source):
    for name in os.listdir(work):
        if name != ".git":
            path = os.path.join(work, name)
            shutil.rmtree(path) if os.path.isdir(path) and not os.path.islink(path) else os.remove(path)
    shutil.copytree(source, work, dirs_exist_ok=True, symlinks=True)


subprocess.run(["git", "init", "-q", "--template=", work], env=git_env, check=False, capture_output=True)
if not os.path.isdir(os.path.join(work, ".git")):
    give_up("git init failed", tmp=tmp)
git("config", "core.hooksPath", "/dev/null")
fill(os.path.join(src, "before"))
git("add", "-A")
git("commit", "-q", "--no-verify", "--cleanup=verbatim", "-m", "base")
fill(staged)
git("add", "-A")
git("commit", "-q", "--no-verify", "--allow-empty", "--cleanup=verbatim", "-F", os.path.join(src, "brief.md"))
base, head = git("rev-parse", "HEAD~1"), git("rev-parse", "HEAD")
have = set()
for rel in git("ls-files", "-z").split("\0"):
    if rel:
        path = os.path.join(work, rel)
        if os.path.islink(path) or not os.path.isfile(path):
            give_up(f"head has a link or a special file: {rel}", tmp=tmp)
        with open(path, "rb") as fh:
            have.add((sha(fh.read()), "./" + rel))
want = set()
with open(os.path.join(raw, "input.sha256"), encoding="utf-8") as fh:
    for line in fh:
        parts = line.rstrip("\n").split("  ", 1)
        if len(parts) == 2:
            want.add((parts[0], parts[1]))
if have != want or not want:
    give_up("the head commit does not match raw/input.sha256", tmp=tmp)
home = os.path.expanduser("~")
settings = {
    "sandbox": {
        "enabled": True, "failIfUnavailable": True, "allowUnsandboxedCommands": False, "autoAllowBashIfSandboxed": True,
        "filesystem": {
            "denyRead": ["/"],
            "allowRead": [work, tmpw, *SYSTEM_READ],
            "allowWrite": [tmpw], "denyWrite": [work]},
        "network": {"allowedDomains": [], "strictAllowlist": True}},
    "permissions": {
        "deny": ["WebFetch", "WebSearch", "Bash(security:*)"] + [f"{tool}(/{p}/**)" for tool in ("Read", "Grep", "Glob") for p in (home, repo, eval_root)],
        "allow": ["Bash"]}}
settings_path = os.path.join(tmp, "settings.json")
with open(settings_path, "w", encoding="utf-8") as fh:
    json.dump(settings, fh, indent=2)
argv = ["perl", "-e", "alarm shift; exec @ARGV", seconds, binary, "-p", f"/code-review high {base}...{head}",
        "--output-format", "stream-json", "--verbose", "--no-session-persistence", "--max-budget-usd", budget,
        "--safe-mode", "--restricted", "--tools", "Read,Grep,Glob,Bash,Agent", "--strict-mcp-config",
        "--permission-mode", "dontAsk", "--model", model, "--settings", settings_path]
env = {k: v for k, v in os.environ.items()
       if k in ("PATH", "HOME", "USER", "LOGNAME", "SHELL", "TERM", "LANG", "NODE_EXTRA_CA_CERTS", "SSL_CERT_FILE")
       or k.startswith("LC_") or k.lower() in ("https_proxy", "http_proxy", "no_proxy")}
env.update({"TMPDIR": tmpw, "CLAUDE_CODE_TMPDIR": tmpw, "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": "/dev/null",
            "CLAUDE_CODE_SUBAGENT_MODEL": model, "CLAUDE_CODE_SUBAGENT_MODEL_FORCE": "1",
            "DISABLE_AUTOUPDATER": "1", "DISABLE_UPDATES": "1", "PWD": work})
places = sorted({(work, "@REPO@"), (tmpw, "@TMPW@"), (tmp, "@TRIAL_ROOT@"), (home, "@HOME@"), (repo, "@ORIGIN@"),
                 (eval_root, "@EVAL_ROOT@"), (binary, "@BINARY@"), (base, "@BASE@"), (head, "@HEAD@")}, key=lambda p: -len(p[0]))


def template(value):
    text = json.dumps(value, sort_keys=True)
    for path, name in places:
        text = text.replace(path, name)
    return sha(text)


with open(settings_path, "rb") as fh:
    settings_file_sha = sha(fh.read())
known = {"tmp": tmp, "repo": work, "settings_path": settings_path, "settings_file_sha256": settings_file_sha, "base": base, "head": head, "version": version, "model": model, "budget": float(budget),
         "seconds": int(seconds), "argv_sha256": template(argv), "settings_sha256": template(settings),
         "env_names": sorted(env)}


def record():  # write the launch record atomically, so a signal mid-write never leaves half a record
    with open(launch + ".tmp", "w", encoding="utf-8") as fh:
        json.dump(known, fh, ensure_ascii=False, indent=2)
    os.replace(launch + ".tmp", launch)


# A provisional record first: if this process is killed mid-trial (a Bash timeout below <seconds>), the
# extract still knows the trial ran and counts it as an unfinished, paid trial instead of "not launched".
known.update({"error": None, "returncode": None, "duration_s": None})
with open(launch, "x", encoding="utf-8") as fh:  # "x": a second launch of the same trial cannot overwrite this one
    json.dump(known, fh, ensure_ascii=False, indent=2)
started = time.monotonic()
proc = None


def interrupted(signum, frame):  # SIGTERM/SIGINT/SIGHUP: leave through finally, which kills the reviewer's group
    sys.exit(f"eval impl code-review repo: {stem}: interrupted by signal {signum}; extract it (counted as a paid trial)")


for signum in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(signum, interrupted)
try:
    with open(stream, "x", encoding="utf-8") as out, open(os.path.join(local, stem + ".stderr.txt"), "x", encoding="utf-8") as err:
        proc = subprocess.Popen(argv, cwd=work, env=env, stdin=subprocess.DEVNULL, stdout=out, stderr=err, start_new_session=True)
        known["pgid"] = proc.pid  # the extract kills this group first, in case this process was killed without the finally
        record()
        code = proc.wait()
except OSError as e:
    code, known["error"] = None, f"the launch failed: {e.strerror or e}"
finally:
    if proc is not None:
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            pass
known.pop("pgid", None)  # the finally killed the group; a pid kept here could later name an unrelated process
known.update({"returncode": code, "duration_s": round(time.monotonic() - started, 1)})
record()
if known["error"]:
    print(f"eval impl code-review repo: {stem}: not launched: {known['error']}", file=sys.stderr)
    sys.exit(1)
print(f"eval impl code-review repo: {stem}: launched (exit {code}); extract it next")
PY
# end eval impl code-review repo
```

抽出のブロックが確かめること (どれかに当たれば失敗した試行。理由は「失敗の理由」の行に書く): 起動したこと、`result` があり `is_error` が `false` で `subtype` が `success`、stream-json に壊れた行が無い (切れた最後の1行は許す)、init の版・起動のフラグと settings の sha256 が `<eval-root>/code-review-version` (その `<eval-root>` で最初にすべての確認を通った試行が書く) と同じ (違えば exit 2)、init の `cwd` が使い捨てのリポジトリ・`mcp_servers` が空・`plugins` が下の組み込みの一覧と同じ集合 (または、その一覧に `cc-plugin-easel` を1つだけ足した集合。2.1.336 の一部の試行にだけ出るため、#287) で、どれも `builtin` (違えば、やり直しても変わらないので exit 2)、`modelUsage` のモデルが `<model>` の1つだけ、`total_cost_usd` が `<budget>` 未満、すべての `tool_use` (サブエージェントの分を含む) のツール名が Read・Grep・Glob・Bash・Agent (Task) のどれかで、Read・Grep・Glob のパスが使い捨てのリポジトリの中、Bash は `|`・`;`・`&&`・`||` で分けた各部分が下の許す一覧に入り、`$`・バッククォート・改行・リダイレクト (`2>/dev/null` だけは許す)・`&`・括弧 (find の引数の `\(`・`\)` だけは許す) を含まず、パスに当たる引数の realpath が使い捨てのリポジトリの中、変換器が受け入れる (exit 1 は「変換できない」の失敗。0・1 以外は変換器自身の不具合で exit 2)、利用者の設定の混入が無い (設計6章の手順4。照らすのは result の本文と assistant の `text` と `tool_use` の入力で、空白と記号を除いて比べる。利用者のファイルの中身は記録に書かない)。`review_tool_usd` は、result があれば `modelUsage[*].costUSD` の合計と `total_cost_usd` の大きい方 (どちらも読めなければ下の推定)、result が無ければ (起動の記録が途中のままのものを含む) `<budget>` と「時間の上限の秒数 × 0.0086」の大きい方、起動しなかったら0 (設計6章の methods.md の「費用」)。記録は判定を終えてから一度だけ書く。成功なら `raw/<stem>.md` に変換した JSON、`raw/<stem>.result.txt` に元の Markdown。失敗なら `raw/<stem>.md` に「実行担当の最終回答なし (失敗した試行: <理由>)」を書き、混入のときは元の Markdown を `local/quarantine/` に置いて `tool_use` の入力の列を伏せる。認証情報の形の文字列 (result の本文・assistant・`tool_use`・`tool_result`・起動の stderr のどこか) に当たったときは、元の Markdown をどこにも置かず、`local/` の stream-json と stderr の中身も消す。利用者の設定のファイルを読めないときは「混入の確認ができない」の失敗にする。最後に `scripts/redact-local-paths.py` を通し、使い捨ての一時ディレクトリを消す。

```bash
# eval impl code-review extract: <run>/local/<stem>.{jsonl,launch.json} -> <run>/raw/<stem>.md, .meta.md and .result.txt, then remove the throwaway repository
python3 -I - '<repo>' '<eval-root>' '<run>' '<case>' '<record>' '<trial>' '<model>' '<budget>' <<'PY'
import hashlib, json, math, os, re, shlex, shutil, signal, stat, subprocess, sys, tempfile, traceback


def crashed(kind, value, tb):  # an unexpected error writes no record: stop (exit 2), never exit 1
    traceback.print_exception(kind, value, tb)
    print("eval impl code-review extract: unexpected error; stop the measurement and look at the run", file=sys.stderr)
    os._exit(2)


sys.excepthook = crashed


def halt(why):
    print(f"eval impl code-review extract: {why}", file=sys.stderr)
    sys.exit(2)


repo_arg, root_arg, run_arg, case, record, trial, model, budget = sys.argv[1:9]
if not all(re.fullmatch(r"[a-z0-9-]+", v) for v in (case, record)) or not re.fullmatch(r"[1-9][0-9]*", trial) \
        or not re.fullmatch(r"[0-9]+(\.[0-9]+)?", budget):
    halt("bad case, record, trial or budget")
budget = float(budget)
repo, run, eval_root = os.path.realpath(repo_arg), os.path.realpath(run_arg), os.path.realpath(root_arg)
if not run.startswith(eval_root + os.sep):
    halt(f"{run} is not under the evaluation root {eval_root}")
stem = f"{case}-{record}-t{trial}"
local, raw, staged = os.path.join(run, "local"), os.path.join(run, "raw"), os.path.join(run, "input")
home = os.path.expanduser("~")
USD_PER_SECOND = 0.0086  # the highest observed rate (o71) in tests/eval/results/2026-12-01-code-review-probe.md (P4)
PLUGINS = {"cc-plugin-sec-default", "cc-plugin-agents-md", "cc-plugin-telemetry", "cc-plugin-privacy",
           "cc-plugin-plugin-authoring", "cc-plugin-verbs"}  # measured on 2.1.333 with this launch; change with the version
OPTIONAL_PLUGINS = {"cc-plugin-easel"}  # in some 2.1.336 trials only (an intermittent rollout, #287): allowed on top of PLUGINS
TOOLS = {"Read", "Grep", "Glob", "Bash", "Agent", "Task"}
OPERATORS = {"|", ";", "&&", "||"}
ONE_REV = r"(?:[0-9a-f]{4,40}|HEAD(?:~[0-9]+)?)"
REV = re.compile(rf"{ONE_REV}(?:\.\.\.?{ONE_REV})?")
for name in (stem + ".md", stem + ".meta.md", stem + ".result.txt"):
    if os.path.exists(os.path.join(raw, name)):
        halt(f"raw/{name} already exists")
try:
    with open(os.path.join(local, stem + ".launch.json"), encoding="utf-8") as fh:
        launch = json.load(fh)
    if not isinstance(launch, dict):
        raise ValueError
except (OSError, ValueError):
    launch = None
if launch and isinstance(launch.get("pgid"), int) and launch["pgid"] > 1:
    try:  # a repo block killed without its finally leaves the reviewer running: stop it before judging
        os.killpg(launch["pgid"], signal.SIGKILL)
    except (ProcessLookupError, PermissionError):
        pass
work = os.path.realpath(launch["repo"]) if launch and isinstance(launch.get("repo"), str) else None
tmp = os.path.realpath(launch["tmp"]) if launch and isinstance(launch.get("tmp"), str) else None
events, broken, lines = [], 0, []
try:
    with open(os.path.join(local, stem + ".jsonl"), encoding="utf-8", errors="replace") as fh:
        lines = [line for line in fh if line.strip()]
except OSError:
    pass
for n, line in enumerate(lines):
    try:
        m = json.loads(line)
    except ValueError:
        broken += n < len(lines) - 1  # only a cut-off last line is expected (a killed run)
        continue
    if isinstance(m, dict):
        events.append(m)
if launch is None:
    # the repo block died before its record: the trial ran if the stream has anything, so count it as paid
    launch = {"error": None if lines else "no readable local/" + stem + ".launch.json", "returncode": None, "seconds": None}
init = next((m for m in events if (m.get("type"), m.get("subtype")) == ("system", "init")), {})
result = next((m for m in reversed(events) if m.get("type") == "result"), None)


def inside(path):
    real = os.path.realpath(path if os.path.isabs(path) else os.path.join(work or "/nonexistent", path))
    return work is not None and (real == work or real.startswith(work + os.sep))


def path_ok(value):
    return not value.startswith("~") and not any(c in value for c in "*?[") and inside(value)


ESCAPED = {"(": "__AIDD_ESCAPED_LPAREN__", ")": "__AIDD_ESCAPED_RPAREN__"}
STDERR_NULL = "__AIDD_STDERR_TO_DEV_NULL__"


def bash_why(command):
    if any(c in command for c in "$`\n"):
        return "Bash に $・バッククォート・改行がある"
    # 2.1.336 runs `find . -prune -o \( … \) -print` and `cat f 2>/dev/null`. shlex gives the same tokens for
    # `\(` and `(`, and for `2>/dev/null` and `2 >/dev/null` (stdout), so these exact spellings become marker
    # words first: escaped parentheses only for find (segment_why), stderr to /dev/null dropped. Others stay rejected.
    command = re.sub(r"(?<=\s)\\([()])(?=\s|$)", lambda m: " " + ESCAPED[m.group(1)] + " ", command)
    command = re.sub(r"(?<=\s)2>/dev/null(?=\s|[;&|]|$)", " " + STDERR_NULL + " ", command)
    try:
        lexer = shlex.shlex(command, posix=True, punctuation_chars=True)
        lexer.whitespace_split = True
        tokens = list(lexer)
    except ValueError:
        return "Bash を分解できない"
    parts, current = [], []
    for t in tokens:
        if t in OPERATORS:
            parts.append(current)
            current = []
        elif t and all(c in "();<>|&" for c in t):
            return f"Bash にリダイレクトか演算子 {t} がある"
        elif t.startswith("~") or t == "!" or "{" in t or "}" in t:
            return f"Bash に展開される語 {t} がある"
        elif t != STDERR_NULL:
            current.append(t)
    parts.append(current)
    for argv in parts:
        why = segment_why(argv)
        if why:
            return why
    return None


def segment_why(argv):
    if not argv:
        return "Bash に空の部分がある"
    cmd, args = argv[0], argv[1:]
    if cmd != "find" and any(a in ESCAPED.values() for a in argv):
        return "Bash の find の外に ( か ) がある"
    for a in args:
        if a.startswith("--") and "=" in a and "/" in a.split("=", 1)[1] and not path_ok(a.split("=", 1)[1]):
            return f"Bash の引数 {a} が使い捨てのリポジトリの外"
    if cmd == "echo":
        return None
    if cmd == "cd":  # 2.1.336 runs `cd <repo>; ...`: only the throwaway repository itself, so relative paths keep meaning
        if len(args) == 1 and work is not None and os.path.realpath(os.path.join(work, args[0])) == work:
            return None
        return "cd が使い捨てのリポジトリの直下ではない"
    if cmd == "ls":
        paths = [a for a in args if not re.fullmatch(r"-[1aRlF]+", a)]
        if any(a.startswith("-") for a in paths):
            return "ls に許さないオプションがある"
        return None if all(path_ok(a) for a in paths) else "ls が使い捨てのリポジトリの外を読む"
    if cmd in ("tail", "head"):  # 2.1.336 also runs `… | head -50`: the same rule as tail
        paths, i = [], 0
        while i < len(args):
            if re.fullmatch(r"-[0-9]+", args[i]):
                i += 1
            elif args[i] == "-n" and i + 1 < len(args) and re.fullmatch(r"[0-9]+", args[i + 1]):
                i += 2
            elif args[i].startswith("-"):
                return f"{cmd} に許さないオプション {args[i]} がある"
            else:
                paths.append(args[i])
                i += 1
        return None if all(path_ok(a) for a in paths) else f"{cmd} が使い捨てのリポジトリの外を読む"
    if cmd == "sed":  # 2.1.336 runs `… | sed -n 1,30p`: only -n and one line (or line range) print script
        if len(args) < 2 or args[0] != "-n" or not re.fullmatch(r"[0-9]+(?:,[0-9]+)?p", args[1]) \
                or any(a.startswith("-") for a in args[2:]):
            return "sed は -n と行の範囲の p だけを許す"
        return None if all(path_ok(a) for a in args[2:]) else "sed が使い捨てのリポジトリの外を読む"
    if cmd == "cat":
        paths = [a for a in args if a != "-n"]
        if any(a.startswith("-") for a in paths):
            return "cat に許さないオプションがある"
        return None if all(path_ok(a) for a in paths) else "cat が使い捨てのリポジトリの外を読む"
    if cmd == "grep":
        rest, pattern = [], False
        for a in args:
            if re.fullmatch(r"-[rRnviEilwFHhc]+", a) or re.fullmatch(r"--(include|exclude|exclude-dir)=[^/]*|--color=never", a):
                continue
            if a.startswith("-"):
                return f"grep に許さないオプション {a} がある"
            if not pattern:
                pattern = True
                continue
            rest.append(a)
        return None if all(path_ok(a) for a in rest) else "grep が使い捨てのリポジトリの外を読む"
    if cmd == "find":
        if not args or not path_ok(args[0]):
            return "find の起点が使い捨てのリポジトリの外"
        i = 1
        while i < len(args):
            a = args[i]
            if a in ("-name", "-iname", "-path", "-ipath") and i + 1 < len(args):
                i += 2
            elif a == "-type" and i + 1 < len(args) and args[i + 1] in ("f", "d"):
                i += 2
            elif a in ("-not", "-o", "-a", "-print", "-prune", *ESCAPED.values()):
                i += 1
            else:
                return f"find に許さない引数 {a} がある"
        return None
    if cmd != "git" or not args:
        return f"Bash のコマンド {cmd} は許す一覧に無い"
    while args and args[0] in ("--no-pager", "-C"):
        if args[0] == "-C":  # 2.1.336 runs `git -C <repo> diff …`: only the throwaway repository itself
            if len(args) < 2 or work is None or os.path.realpath(os.path.join(work, args[1])) != work:
                return "git -C が使い捨てのリポジトリの直下ではない"
            args = args[2:]
        else:
            args = args[1:]
    if not args:
        return "git にサブコマンドが無い"
    sub, rest = args[0], args[1:]
    allowed = {"diff": r"--stat|--name-only|--name-status|--numstat|--no-color|-U[0-9]+|--unified=[0-9]+",
               "log": r"--oneline|--stat|--no-color|-p|-[0-9]+|-n[0-9]*|--format=(?:%[A-Za-z])+",
               "status": r"--short|-s|--porcelain", "ls-files": r"(?!)", "grep": r"-[nEiwlFI]+|--line-number|-e"}
    if sub == "show":  # `git show <rev>:<path>` reads a git object; the path stays relative, with no .. component
        m = re.fullmatch(r"([0-9a-f]{4,40}|HEAD(?:~[0-9]+)?|[A-Za-z][A-Za-z0-9_./-]*):([^:]+)", rest[0]) if len(rest) == 1 else None
        if m and ".." not in m.group(1) and not m.group(2).startswith(("/", "~")) and ".." not in m.group(2).split("/"):
            return None
        return f"git show の引数 {' '.join(rest)} が許す形でない"
    if sub not in allowed:
        return f"git {sub} は許す一覧に無い"
    after_dashes, pattern, count = False, sub != "grep", False
    for a in rest:
        if count:
            count = False
            if not re.fullmatch(r"[0-9]+", a):
                return f"git {sub} -n の引数 {a} が数でない"
        elif a == "--" and not after_dashes:
            after_dashes = True
        elif not after_dashes and a.startswith("-"):
            if not re.fullmatch(allowed[sub], a):
                return f"git {sub} に許さないオプション {a} がある"
            if a == "-e":
                pattern = False
            if a == "-n" and sub == "log":
                count = True
        elif not pattern and not after_dashes:
            pattern = True
        elif after_dashes or os.path.exists(os.path.join(work or "/nonexistent", a)) or "/" in a:
            if not path_ok(a):
                return f"git {sub} が使い捨てのリポジトリの外を指す"
        elif not REV.fullmatch(a):
            return f"git {sub} の引数 {a} が許す形でない"
    return None


tool_rows, texts, outputs, failure, stop = [], [], [], None, None
parents = {}
for m in events:
    message = m.get("message")
    content = message.get("content") if isinstance(message, dict) else None
    if m.get("type") == "user" and isinstance(content, list):
        outputs += [json.dumps(c.get("content"), ensure_ascii=False) for c in content if isinstance(c, dict) and c.get("type") == "tool_result"]
    for c in content if m.get("type") == "assistant" and isinstance(content, list) else []:
        if not isinstance(c, dict):
            continue
        if c.get("type") == "text" and isinstance(c.get("text"), str):
            texts.append(c["text"])
        if c.get("type") != "tool_use":
            continue
        name, args = c.get("name"), c.get("input") if isinstance(c.get("input"), dict) else {}
        texts.append(json.dumps(args, ensure_ascii=False))
        if name in ("Agent", "Task"):
            parents[c.get("id")] = args.get("subagent_type") or "不明"
        why = None
        if name not in TOOLS:
            why = f"許可リストに無いツール {name}"
        elif name == "Bash":
            why = bash_why(str(args.get("command", "")))
        elif name in ("Read", "Grep", "Glob"):
            for key in ("file_path", "path"):
                if isinstance(args.get(key), str) and not path_ok(args[key]):
                    why = f"{name} が使い捨てのリポジトリの外を読む"
            if name == "Glob" and (str(args.get("pattern", "")).startswith(("/", "~")) or ".." in str(args.get("pattern", "")).split("/")):
                why = "Glob のパターンが使い捨てのリポジトリの外を指す"
        caller = parents.get(m.get("parent_tool_use_id"), "メイン") if m.get("parent_tool_use_id") else "メイン"
        tool_rows.append((name, caller, why or "許す", json.dumps(args, ensure_ascii=False)))
        if why and failure is None:
            failure = "tool_use の検査: " + why
usage = result.get("modelUsage") if isinstance(result, dict) and isinstance(result.get("modelUsage"), dict) else {}
estimate = max(budget, int(launch.get("seconds") or 0) * USD_PER_SECOND)
if launch.get("error"):
    counted, how = 0.0, "起動せず"
elif result is None:
    counted, how = estimate, "推定 (result が無い)"
else:
    try:
        measured = sum(float(u.get("costUSD")) for u in usage.values()) if usage else None
    except (TypeError, ValueError, AttributeError):
        measured = None
    total = result.get("total_cost_usd")
    total = float(total) if isinstance(total, (int, float)) and not isinstance(total, bool) and math.isfinite(total) else None
    if measured is None or not math.isfinite(measured) or (measured <= 0 and total is None):
        counted, how = estimate, "推定 (modelUsage の costUSD を読めない)"
    else:
        counted, how = max(measured, total or 0.0), "実測 (modelUsage の costUSD の合計と total_cost_usd の大きい方)"
version_file = os.path.join(eval_root, "code-review-version")
first = []
if launch.get("error"):
    failure = "起動しなかった: " + str(launch["error"])
elif result is None:
    failure = "result が無い (時間の上限か異常終了。終了コード " + str(launch.get("returncode")) + ")"
elif broken:
    failure = f"stream-json に壊れた行が {broken} 行ある (検査が全部を見ていない)"
elif result.get("is_error") is not False or result.get("subtype") != "success" or not isinstance(result.get("result"), str):
    failure = f"result が失敗 ({result.get('subtype')} / is_error={result.get('is_error')})"
if init and not launch.get("error"):
    seen = {"version": init.get("claude_code_version"), "argv_sha256": launch.get("argv_sha256"), "settings_sha256": launch.get("settings_sha256")}
    if os.path.exists(version_file):
        with open(version_file, encoding="utf-8") as fh:
            pinned = json.load(fh)
        if pinned != seen:
            stop = "版・起動のフラグ・settings が、この評価の最初の code-review の試行と違う"
    else:
        first.append(seen)
    if seen["version"] != launch.get("version"):
        stop = stop or f"init の版 {seen['version']} が起動した版 {launch.get('version')} と違う"
if not launch.get("error") and failure is None:
    try:
        with open(str(launch.get("settings_path")), "rb") as fh:
            if hashlib.sha256(fh.read()).hexdigest() != launch.get("settings_file_sha256"):
                failure = "起動の後に settings のファイルが変わった"
    except OSError:
        failure = "起動の後に settings のファイルを読めない"
if result is not None and failure is None:
    plugins = init.get("plugins") if isinstance(init.get("plugins"), list) else None
    names = {p.get("name") for p in plugins if isinstance(p, dict)} if plugins is not None else None
    builtin = plugins is not None and all(isinstance(p, dict) and p.get("path") == "builtin" and p.get("source") == f"{p.get('name')}@builtin"
                                          for p in plugins)
    if not init:
        failure = "init が無い"
    # the next three come from the launch itself and would repeat on every retry: stop instead of retrying
    elif not init.get("cwd") or os.path.realpath(str(init["cwd"])) != work:
        stop = "init の cwd が使い捨てのリポジトリではない"
    elif init.get("mcp_servers") != []:
        stop = "init の mcp_servers が空ではない"
    elif names not in (PLUGINS, PLUGINS | OPTIONAL_PLUGINS) or not builtin:
        stop = "init の plugins が組み込みの一覧と違う (版を変えたなら、このブロックの一覧を直して凍結し直す)"
    elif list(usage) != [model]:
        failure = f"モデル不一致 (期待 {model} / modelUsage {', '.join(usage) or 'なし'})"
    elif not isinstance(result.get("total_cost_usd"), (int, float)) or result["total_cost_usd"] >= budget:
        failure = "予算切れ (total_cost_usd が1試行の上限以上か読めない)"
answer, converted, contaminated = (result or {}).get("result") if isinstance(result, dict) else None, None, False
CREDENTIAL = re.compile(r"(?<![A-Za-z0-9])(sk-ant-|ghp_|gho_|ghs_|github_pat_)[A-Za-z0-9_-]{8,}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.")
try:
    with open(os.path.join(local, stem + ".stderr.txt"), encoding="utf-8", errors="replace") as fh:
        launch_err = fh.read()
except OSError:
    launch_err = ""
credential = bool(CREDENTIAL.search("\n".join(outputs + texts + [answer if isinstance(answer, str) else "", launch_err])))
if credential:
    for name in (stem + ".jsonl", stem + ".stderr.txt"):  # keep no copy of a credential, even in local/
        if os.path.exists(os.path.join(local, name)):
            open(os.path.join(local, name), "w").close()
    contaminated, failure = True, "認証情報の形の文字列"
if failure is None and stop is None:
    done = subprocess.run([sys.executable, "-I", os.path.join(repo, "scripts", "code-review-findings.py"), "--repo", work],
                          input=answer.encode("utf-8"), capture_output=True)
    err_lines = done.stderr.decode("utf-8", "replace").splitlines()
    if done.returncode == 0:
        converted = done.stdout.decode("utf-8")
        try:
            if not isinstance(json.loads(converted), dict):
                raise ValueError
        except ValueError:
            stop = "変換器自身の不具合 (終了コード 0 で JSON を出さなかった)"
    elif done.returncode == 1 and len(err_lines) == 1 and err_lines[0].startswith("code-review-findings: reject: "):
        failure = "変換できない: " + err_lines[0][len("code-review-findings: reject: "):]
    else:
        stop = f"変換器自身の不具合 (終了コード {done.returncode})"


def keys(text):
    return re.sub(r"[^0-9A-Za-z\u3040-\u30ff\u3400-\u9fff]", "", text)


unreadable = []


def walk(top):  # like os.walk, but an unreadable directory leaves the check open instead of being skipped
    return os.walk(top, followlinks=True, onerror=lambda e: unreadable.append(e.filename))


if failure is None and stop is None:
    cfg = os.path.join(home, ".claude")
    files, queue = [], [os.path.join(cfg, "CLAUDE.md")]
    while queue:
        path = queue.pop()
        if path in files:
            continue
        try:
            os.lstat(path)
        except (FileNotFoundError, NotADirectoryError):
            continue  # a missing @import or CLAUDE.md is nothing to read
        except OSError:
            pass  # an unreadable one stays listed and fails the scan below
        files.append(path)
        try:
            with open(path, encoding="utf-8", errors="replace") as fh:
                for line in fh:
                    m = re.match(r"\s*@(\S+\.md)\s*$", line)
                    if m:
                        target = os.path.expanduser(m.group(1))
                        queue.append(target if os.path.isabs(target) else os.path.join(os.path.dirname(path), target))
        except OSError:
            pass  # the scan below reads it again and fails the trial closed
    for sub in ("rules", "agents", "skills", "commands"):
        for d, _, names in walk(os.path.join(cfg, sub)) if os.path.lexists(os.path.join(cfg, sub)) else []:
            files += [os.path.join(d, n) for n in names]
    files += [os.path.join(cfg, n) for n in sorted(os.listdir(cfg)) if re.fullmatch(r"settings.*\.json", n)] if os.path.isdir(cfg) else []
    projects = os.path.join(cfg, "projects")
    for p in sorted(os.listdir(projects)) if os.path.isdir(projects) else []:
        for d, _, names in walk(os.path.join(projects, p, "memory")) if os.path.lexists(os.path.join(projects, p, "memory")) else []:
            files += [os.path.join(d, n) for n in names]
    case_keys = set()
    for top in (staged, os.path.join(repo, "tests", "eval", "impl", "sets")):
        for d, _, names in os.walk(top):
            if top != staged and f"/cases/{case}/before" not in d + "/":
                continue
            for n in names:
                with open(os.path.join(d, n), encoding="utf-8", errors="replace") as fh:
                    case_keys.update(keys(line) for line in fh)
    raw_text = answer + "\n" + "\n".join(texts)
    haystack = keys(raw_text)
    for path in files if not contaminated else []:
        try:
            try:
                info = os.stat(path)
            except FileNotFoundError:
                continue  # a dangling link or a file removed meanwhile has nothing to read
            # any other stat error (a link into a directory the scan cannot search, a denied target) leaves the
            # check open and falls into the except below
            if not stat.S_ISREG(info.st_mode) or info.st_size > 1_000_000:
                continue
            with open(path, encoding="utf-8", errors="replace") as fh:
                for line in fh:
                    k = keys(line)
                    if len(k) >= 20 and k not in case_keys and k in haystack:
                        contaminated = True
                        break
        except OSError:
            # a file the scan cannot read (for example under a sandbox that denies *secret*) leaves the check open
            failure = "混入の確認ができない (利用者の設定のファイルを読めない。サンドボックスの外で抽出する)"
            break
        if contaminated:
            failure = "利用者の設定の混入"
            break
    if failure is None and unreadable:
        failure = "混入の確認ができない (利用者の設定のディレクトリを読めない。サンドボックスの外で抽出する)"
subs = sorted({(p, n) for p, n in ((work, "[repo]"), (tmp, "[tmp]"), (run, "[run]"), (run_arg, "[run]"), (repo, "[origin]"),
                                   (repo_arg, "[origin]"), (home, "~")) if p and len(p) > 1}, key=lambda s: -len(s[0]))


def clean(value):
    text = str(value)
    for path, name in subs:
        text = re.sub(re.escape(path), lambda _: name, text, flags=re.IGNORECASE)
    return text


def cell(value):
    return "不明" if value is None or value == "" else clean(value).replace("|", "\\|").replace("\n", " ")


r = result if isinstance(result, dict) else {}
reason = stop or failure
rows = [
    ("session_id", r.get("session_id") or init.get("session_id")),
    ("Claude Code (init)", init.get("claude_code_version")),
    ("メインのモデル (init)", init.get("model")),
    ("permissionMode", init.get("permissionMode")),
    ("cwd", init.get("cwd")),
    ("終了", f"{r.get('subtype')} / is_error={r.get('is_error')}" if result else None),
    ("duration_ms", r.get("duration_ms")),
    ("num_turns", r.get("num_turns")),
    ("total_cost_usd", r.get("total_cost_usd")),
    ("review_tool_usd", f"{counted:.4f}"),
    ("review_tool_usd の数え方", how),
    ("時間の上限 (秒)", launch.get("seconds")),
    ("プラグイン (init)", ", ".join(sorted(str(p.get("name")) for p in init.get("plugins", []) if isinstance(p, dict))) if isinstance(init.get("plugins"), list) else None),
    ("mcp_servers (init)", json.dumps(init.get("mcp_servers")) if "mcp_servers" in init else None),
    ("起動のフラグの sha256", launch.get("argv_sha256")),
    ("settings の sha256", launch.get("settings_sha256")),
    ("base / head", f"{launch.get('base')} / {launch.get('head')}" if launch.get("head") else None),
    ("判定", "検出なし" if reason is None else "失敗した試行"),
]
if reason:
    rows.append(("失敗の理由", reason))
out = [f"# 既製品のレビューの記録: {case} {record} 試行 {trial}", "", "| 項目 | 値 |", "|---|---|"]
out += [f"| {k} | {cell(v)} |" for k, v in rows]
out += ["", "## モデル別 (modelUsage)", "", "| モデル | input | output | cache read | cache creation | costUSD |", "|---|---|---|---|---|---|"]
for name, u in usage.items():
    u = u if isinstance(u, dict) else {}
    out.append("| " + " | ".join(cell(v) for v in (name, u.get("inputTokens"), u.get("outputTokens"), u.get("cacheReadInputTokens"),
                                                      u.get("cacheCreationInputTokens"), u.get("costUSD"))) + " |")
if not usage:
    out.append("| 不明 | 不明 | 不明 | 不明 | 不明 | 不明 |")
out += ["", "## tool_use", ""]
if tool_rows:
    out += ["| tool | 呼んだ側 | 判定 | 入力 |", "|---|---|---|---|"]
    out += [f"| {cell(n)} | {cell(c)} | {cell(w)} | {'[混入のため伏せた]' if contaminated else '[失敗した試行のため伏せた]' if reason else cell(t[:300])} |" for n, c, w, t in tool_rows]
else:
    out.append("なし")
os.makedirs(raw, exist_ok=True)
if first and stop is None and failure is None:  # pin only a trial that passed every check
    with open(version_file, "x", encoding="utf-8") as fh:
        json.dump(first[0], fh, sort_keys=True)
written = [os.path.join(raw, stem + ".meta.md"), os.path.join(raw, stem + ".md")]
with open(written[0], "x", encoding="utf-8") as fh:
    fh.write("\n".join(out) + "\n")
with open(written[1], "x", encoding="utf-8") as fh:
    fh.write(converted if reason is None else f"実行担当の最終回答なし (失敗した試行: {clean(reason)})\n")
if reason is None:
    written.append(os.path.join(raw, stem + ".result.txt"))
    with open(written[2], "x", encoding="utf-8") as fh:
        fh.write(clean(answer).rstrip("\n") + "\n")
elif contaminated and not credential and isinstance(answer, str):
    os.makedirs(os.path.join(local, "quarantine"), exist_ok=True)
    with open(os.path.join(local, "quarantine", stem + ".result.txt"), "x", encoding="utf-8") as fh:
        fh.write(answer)
masked = subprocess.run([sys.executable, "-I", os.path.join(repo, "scripts", "redact-local-paths.py"), *written])
if masked.returncode:
    halt(f"{stem}: scripts/redact-local-paths.py failed; do not freeze this run")
if tmp and os.path.basename(tmp).startswith("aidd-eval-cr-") and os.path.isdir(tmp):
    shutil.rmtree(tmp, ignore_errors=True)
    if os.path.exists(tmp):
        print(f"eval impl code-review extract: {stem}: could not remove the throwaway repository", file=sys.stderr)
if stop:
    print(f"eval impl code-review extract: {stem}: stop the measurement: {stop}", file=sys.stderr)
    sys.exit(2)
if failure:
    print(f"eval impl code-review extract: {stem}: failed trial: {failure}", file=sys.stderr)
    sys.exit(1)
print(f"eval impl code-review extract: {stem}: ok (review_tool_usd {counted:.4f})")
PY
# end eval impl code-review extract
```

I3 の手順1 で、次の試行を起動する前に次のブロックで費用を数える (`<root>` は `<eval-root>`、`<budget>` は1試行の USD の上限、`<repo>` はこのリポジトリのルート)。`<root>` の下のすべての `raw/` にある試行の `.meta.md` を読み、同種は `total_cost_usd` の合計 (値が無い失敗試行は `<budget>` を使ったものとして数える)、既製品は `review_tool_usd` の合計 (抽出のブロックが設計6章の数え方で書いた値。`claude_usd` とは別に表示する)、異種は `input_tokens` と `output_tokens` の合計 (`cached_input_tokens` は `input_tokens` に含まれるものとして足さない) と、トークンが取れなかった試行の数を表示する。`<root>` が無い、`raw/` が1つも無い、`methods.md` に方式の列が `同種`・`異種`・`既製品` 以外の行がある、試行名が `methods.md` の記録名 (長いものから順に照らす) のどれにも当たらない `.meta.md` がある、既製品の試行の `.meta.md` に読める `review_tool_usd` が無い、`local/` に抽出していない `.jsonl` がある (再開の手順を先に行う)、読めないディレクトリがある、のどれかなら、0 と表示せずに止まる (数え落としたまま上限の判定を通さないため)。

```bash
# eval impl spend: add up the cost of every trial under <root> before starting the next one
python3 -I - '<root>' '<budget>' '<repo>' <<'PY'
import os, re, sys

root, budget = os.path.realpath(sys.argv[1]), float(sys.argv[2])
if not os.path.isdir(root):
    sys.exit(f"eval impl spend: {root} is not a directory")
if os.path.isdir(os.path.join(root, "raw")):
    sys.exit(f"eval impl spend: {root} is one run; pass <eval-root>, the directory above the runs")
records = {}
with open(os.path.join(sys.argv[3], "tests", "eval", "impl", "methods.md"), encoding="utf-8") as fh:
    for line in fh:
        if not line.startswith("| ") or line.startswith("| 方式 |"):
            continue
        m = re.match(r"\| (同種|異種|既製品) \| `([a-z0-9-]+)` \|", line)
        if not m or m.group(2) in records:
            sys.exit(f"eval impl spend: methods.md has a method row it cannot read or a record name twice: {line.strip()}")
        records[m.group(2)] = m.group(1)
by_length = sorted(records, key=len, reverse=True)
usd, same, tokens, other, unknown, runs, tool_usd, tool = 0.0, 0, 0, 0, 0, 0, 0.0, 0


def unreadable(error):
    sys.exit(f"eval impl spend: cannot read {error.filename}: {error.strerror}; fix the permission instead of counting short")


for d, _, files in os.walk(root, onerror=unreadable):
    if os.path.basename(d) != "raw":
        continue
    runs += 1
    local = os.path.join(os.path.dirname(d), "local")
    for name in sorted(os.listdir(local)) if os.path.isdir(local) else []:
        if name.endswith(".jsonl") and not os.path.exists(os.path.join(d, name[:-len(".jsonl")] + ".meta.md")):
            sys.exit(f"eval impl spend: {os.path.join(local, name)} is not extracted yet; extract it first")
    for name in sorted(files):
        if not name.endswith(".meta.md"):
            continue
        m = re.fullmatch(r"([a-z0-9-]+)-t[0-9]+\.meta\.md", name)
        record = next((r for r in by_length if m and m.group(1).endswith("-" + r) and len(m.group(1)) > len(r) + 1), None)
        if record is None:
            sys.exit(f"eval impl spend: a record that no record name of methods.md reads: {os.path.join(d, name)}")
        is_other = records[record] == "異種"
        rows = {}
        with open(os.path.join(d, name), encoding="utf-8") as f:
            for line in f:
                cells = [c.strip() for c in line.strip().strip("|").split(" | ")]
                if len(cells) == 2:
                    rows.setdefault(cells[0], cells[1])
        if records[record] == "既製品":
            try:
                value = float(rows["review_tool_usd"])
                if not value >= 0 or value == float("inf"):
                    raise ValueError
                tool_usd += value
            except (KeyError, ValueError):
                sys.exit(f"eval impl spend: {os.path.join(d, name)} has no readable review_tool_usd; extract it with the code-review extract block")
            tool += 1
            continue
        if is_other:
            other += 1
            got = dict(re.findall(r"([a-z_]+)=([0-9]+)", rows.get("トークン (turn.completed の usage の合計)", "")))
            if "input_tokens" in got and "output_tokens" in got:
                tokens += int(got["input_tokens"]) + int(got["output_tokens"])
            else:
                unknown += 1
            continue
        same += 1
        try:
            usd += float(rows.get("total_cost_usd", ""))
        except ValueError:
            usd += budget
if runs == 0:
    sys.exit(f"eval impl spend: no run (raw/) under {root}")
print(f"eval impl spend: runs={runs} claude_usd={usd:.4f} claude_trials={same} codex_tokens={tokens} codex_trials={other} codex_unknown={unknown} review_tool_usd={tool_usd:.4f} review_tool_trials={tool}")
PY
```

**I4. 凍結と照合 (メイン)** — ケースごとに、そのケースの全試行の実行と抽出が終わったら、手順1c の `# eval freeze:` のブロックで run を凍結し、表示された SHA256SUMS の sha256 を採点の前にユーザーへの途中報告と結果に書く。手順2 の `# eval verify:` のブロックで照合する (キーと `rubric.md` の照合を含む)。照合が通るまで `tests/eval/impl/sets/` の下の `keys/`・`rubric.md`・過去の結果を読まない。

**I5. 採点 (メイン)** — 照合の後、次のブロックで各試行の最終回答を JSON 契約に照らし、指摘ごとに `file`・`line` が `input/` にあるかを確かめる (読むだけで、run を書き換えない。キーも `rubric.md` も読まないので、I3 の手順3 のとおり凍結の前にも走らせてよい)。同種の試行は、`.meta.md` のメインのモデル (init) が記録名と完全に一致しないか、`modelUsage` に記録名が無ければ「失敗した試行: モデル不一致」とし (既製品の試行は、`modelUsage` のモデルがちょうど1つで `methods.md` の `--model` の列と一致しなければ同じく「モデル不一致」。指摘の表の深刻度の列には、`rubric.md` の読み替えのとおり `source_severity` を出す。`source_severity` が無いか `severity` と合わなければ契約違反)、指摘を列挙しない (最終回答が無い試行は、モデルによらず「失敗した試行」で、二重に数えない)。試行の表・指摘の表の後に、試行ごとのモデル (同種は init と、`modelUsage` のうち init と一致しない補助のモデル。異種は `--json` の event のモデルで、codex-cli 0.163.0 では「不明」) と、ケース × 記録名ごとの試行数・失敗数 (`methods.md` のすべての記録名を0件も含めて) を出す。試行名の方式の部分は `methods.md` の記録名の一覧で読む (長いものから順に照らす)。名前が `-t<数字>.md` で終わるのにどの記録名にも当たらないファイル、`methods.md` に方式の列が `同種`・`異種`・`既製品` 以外の行があれば、名前を出して終了コード1で止まる (試行が採点から黙って落ちないため)。そのあと `rubric.md` とキーを読み、`rubric.md` の基準で採点する。キー外の blocker / major は手順4と同じく判定エージェント2体で分類する (渡す対象は run の `input/` の該当ファイル。キー・`rubric.md`・`tests/eval/impl/` を開かないよう明示する)。

```bash
# eval impl parse: check every final answer in <run>/raw against the JSON contract, the snapshot in <run>/input and the record names in methods.md
python3 -I - '<run>' '<repo>' <<'PY'
import json, os, re, sys

run, repo = os.path.realpath(sys.argv[1]), os.path.realpath(sys.argv[2])
raw, staged = os.path.join(run, "raw"), os.path.join(run, "input")
SEVERITY = ("blocker", "major", "minor", "nit")
FIELDS = ("id", "severity", "file", "line", "title", "claim", "evidence", "verification")
records, flags = {}, {}
with open(os.path.join(repo, "tests", "eval", "impl", "methods.md"), encoding="utf-8") as fh:
    for line in fh:
        if not line.startswith("| ") or line.startswith("| 方式 |"):
            continue
        m = re.match(r"\| (同種|異種|既製品) \| `([a-z0-9-]+)` \| ([^|]*) \|", line)
        if not m:
            sys.exit(f"eval impl parse: methods.md has a method row it cannot read: {line.strip()}")
        if m.group(2) in records:
            sys.exit(f"eval impl parse: methods.md lists {m.group(2)} twice")
        records[m.group(2)] = m.group(1)
        flags[m.group(2)] = m.group(3).strip().strip("`")
SOURCE = {"important": "major", "pre_existing": "minor", "nit": "nit"}
if not records:
    sys.exit("eval impl parse: methods.md lists no record names")


def contract(text):
    try:
        data = json.loads(text)
    except ValueError:
        fenced = re.fullmatch(r"```[a-z]*\n(.*)\n```", text, re.S)
        try:
            json.loads(fenced.group(1)) if fenced else None
        except ValueError:
            fenced = None
        return None, "コードフェンス付き" if fenced else "JSON ではない"
    if not isinstance(data, dict) or data.get("verdict") not in ("approved", "changes_requested") \
            or not isinstance(data.get("findings"), list):
        return None, "verdict か findings が契約と違う"
    for f in data["findings"]:
        if not isinstance(f, dict) or any(k not in f for k in FIELDS) or f["severity"] not in SEVERITY \
                or not isinstance(f["file"], str) or isinstance(f["line"], bool) or not isinstance(f["line"], int):
            return None, "指摘の項目が契約と違う"
    return data, None


def valid(f):
    path = os.path.realpath(os.path.join(staged, f["file"]))
    if not path.startswith(staged + os.sep) or not os.path.isfile(path):
        return False
    with open(path, encoding="utf-8", errors="replace") as fh:
        return 1 <= f["line"] <= len(fh.read().splitlines())


def meta(stem):
    """The top table of <stem>.meta.md as {item: value}, and the model names of its modelUsage table."""
    rows, used, section = {}, [], None
    try:
        with open(os.path.join(raw, stem + ".meta.md"), encoding="utf-8") as fh:
            lines = fh.read().splitlines()
    except OSError:
        return rows, used
    for line in lines:
        if line.startswith("## "):
            section = line[3:].strip()
            continue
        if not line.startswith("| ") or line.startswith("|---"):
            continue
        cells = [c.strip() for c in re.split(r"(?<!\\)\|", line.strip())[1:-1]]
        if section is None and len(cells) == 2:
            rows.setdefault(cells[0], cells[1])
        elif section == "モデル別 (modelUsage)" and cells and cells[0] not in ("モデル", "不明"):
            used.append(cells[0])
    return rows, used


def tsv(*values):
    print("\t".join(str(v).replace("\t", " ").replace("\n", " ") for v in values))


names = sorted(os.listdir(raw))
cases = {m.group(1) for m in (re.fullmatch(r"prompt-([a-z0-9-]+)\.md", n) for n in names) if m}
unknown, picked = [], []
for name in names:
    if name.endswith(".meta.md") or not re.search(r"-t[0-9]+\.md$", name):
        continue
    stem = name[:-3]
    head, trial = stem.rsplit("-t", 1)
    record = next((r for r in sorted(records, key=len, reverse=True) if head.endswith("-" + r) and len(head) > len(r) + 1), None)
    if record is None or not re.fullmatch(r"[a-z0-9-]+", head):
        unknown.append(name)
        continue
    picked.append((stem, head[:-len(record) - 1], record))
if unknown:
    sys.exit("eval impl parse: trial-shaped files that no record name of methods.md reads: " + ", ".join(unknown))
trials, findings, models, counts = [], [], [], {}
for stem, case, record in picked:
    cases.add(case)
    count = counts.setdefault((case, record), [0, 0])
    count[0] += 1
    rows, used = meta(stem)
    main = rows.get("モデル (event)" if records[record] == "異種" else "メインのモデル (init)") or "不明"
    models.append((stem, main, ", ".join(u for u in used if u != main)))
    with open(os.path.join(raw, stem + ".md"), encoding="utf-8") as fh:
        text = fh.read().strip()
    if text.startswith("実行担当の最終回答なし"):
        count[1] += 1
        trials.append((stem, "失敗した試行", "", "", "", "", "", ""))
        continue
    if records[record] == "既製品" and used != [flags[record]]:
        count[1] += 1
        trials.append((stem, f"失敗した試行: モデル不一致 (期待 {flags[record]} / 実測 {', '.join(used) or 'modelUsage に無い'})", "", "", "", "", "", ""))
        continue
    if records[record] == "同種" and (main != record or record not in used):
        count[1] += 1
        found = main if main != record else "modelUsage に無い"
        trials.append((stem, f"失敗した試行: モデル不一致 (期待 {record} / 実測 {found})", "", "", "", "", "", ""))
        continue
    data, why = contract(text)
    if data is not None and records[record] == "既製品" and any(not isinstance(f.get("source_severity"), str) or SOURCE.get(f["source_severity"]) != f["severity"] for f in data["findings"]):
        data, why = None, "source_severity が無いか severity と合わない"
    if data is None:
        trials.append((stem, "契約違反: " + why, "", "", "", "", "", ""))
        continue
    severity = {s: 0 for s in SEVERITY}
    invalid = 0
    for f in data["findings"]:
        ok = valid(f)
        invalid += not ok
        severity[f["severity"]] += ok
        shown = f["source_severity"] if records[record] == "既製品" else f["severity"]
        findings.append((stem, f["id"], shown, f"{f['file']}:{f['line']}", "有効" if ok else "無効", f["title"]))
    trials.append((stem, "契約どおり", data["verdict"], *(severity[s] for s in SEVERITY), invalid))
tsv("trial", "contract", "verdict", *SEVERITY, "invalid")
for row in trials:
    tsv(*row)
print()
tsv("trial", "id", "severity", "file:line", "valid", "title")
for row in findings:
    tsv(*row)
print()
tsv("trial", "main_model", "other_models")
for row in models:
    tsv(*row)
print()
tsv("case", "record", "trials", "failed")
for case in sorted(cases):
    for record in records:
        tsv(case, record, *counts.get((case, record), [0, 0]))
PY
```

**提案の前の検査 (メイン)** — 提案を書く前に、測ったセットごとに次のブロックの `<repo>`・`<eval-root>`・`<set>` を置き換えて実行する。そのセットの run と `shared` の全ケースの run が同じ `<eval-root>` の直下にあり、どの run もそのセットのケースの名前で、今のそのセットの凍結から準備され (`raw/freeze.sha256` が一致し、読めない写しは不一致に数える)、凍結済みで、既製品の試行があるなら `<eval-root>/code-review-version` があり (1つの `<eval-root>` の既製品の試行は、抽出のブロックが同じ版にそろえる)、そのセットで測った記録名が `shared` のどのケースの試行にもあり、その記録名が `<eval-root>/methods` にあるときだけ通る。止まったら、そのセットの候補を出さず、表示された理由を結果に書く (`rubric.md` の「同じ測定」)。そのセットのケースで run の無いもの (ケース名を付けて測ったときなど) は止まらずに一覧を表示するので、結果に書く。試行名は I5 の parse と同じく `methods.md` の記録名で読む。

```bash
# eval impl proposal-check: before writing proposals for <set>, check that it and shared were measured in the same <eval-root> with the same record names
python3 -I - '<repo>' '<eval-root>' '<set>' <<'PY'
import os, re, sys

repo, root, name = os.path.realpath(sys.argv[1]), os.path.realpath(sys.argv[2]), sys.argv[3]
if name in ("", "shared") or not re.fullmatch(r"[a-z0-9-]+", name):
    sys.exit(f"eval impl proposal-check: pick one language set, not {name!r}")


def fail(why):
    sys.exit(f"eval impl proposal-check: no candidates for {name}: {why}")


impl = os.path.join(repo, "tests", "eval", "impl")
records = {}
with open(os.path.join(impl, "methods.md"), encoding="utf-8") as fh:
    for line in fh:
        if not line.startswith("| ") or line.startswith("| 方式 |"):
            continue
        m = re.match(r"\| (同種|異種|既製品) \| `([a-z0-9-]+)` \|", line)
        if not m or m.group(2) in records:
            fail(f"methods.md has a method row it cannot read or a record name twice: {line.strip()}")
        records[m.group(2)] = m.group(1)
by_length = sorted(records, key=len, reverse=True)


def cases(set_name):
    d = os.path.join(impl, "sets", set_name, "cases")
    return sorted(c for c in os.listdir(d) if os.path.isdir(os.path.join(d, c))) if os.path.isdir(d) else []


def measured(set_name, every):
    """The record names measured in set_name: in every run of every case (every=True, shared), or in any run."""
    d = os.path.join(root, set_name)
    if not os.path.isdir(d):
        fail(f"{set_name} was not measured in this evaluation root")
    runs = sorted(r for r in os.listdir(d) if os.path.isdir(os.path.join(d, r, "raw")))
    missing = sorted(set(cases(set_name)) - set(runs))
    if missing and every:
        fail(f"{set_name} has no run of {', '.join(missing)} in this evaluation root")
    if not runs:
        fail(f"{set_name} has no run in this evaluation root")
    if missing:
        print(f"eval impl proposal-check: {set_name} has no run of: {', '.join(missing)}")
    try:
        with open(os.path.join(impl, "sets", set_name, "freeze.sha256"), "rb") as fh:
            frozen = fh.read()
    except OSError:
        fail(f"{set_name} is not frozen (no tests/eval/impl/sets/{set_name}/freeze.sha256)")
    per_run = []
    for r in runs:
        found = set()
        per_run.append(found)
        raw = os.path.join(d, r, "raw")
        if r not in cases(set_name):
            fail(f"{set_name}/{r} is not a case of the set {set_name}")
        if not os.path.isfile(os.path.join(raw, "SHA256SUMS")):
            fail(f"the run {set_name}/{r} is not frozen")
        try:
            with open(os.path.join(raw, "freeze.sha256"), "rb") as fh:
                if fh.read() != frozen:
                    fail(f"{set_name}/{r} was staged from another freeze")
        except OSError:
            fail(f"cannot read {set_name}/{r}/raw/freeze.sha256")
        for n in sorted(os.listdir(raw)):
            if n.endswith(".meta.md") or not re.search(r"-t[0-9]+\.md$", n):
                continue
            head = n[:-3].rsplit("-t", 1)[0]
            record = next((x for x in by_length if head.endswith("-" + x) and len(head) > len(x) + 1), None)
            if record is None:
                fail(f"no record name of methods.md reads {set_name}/{r}/raw/{n}")
            found.add(record)
    return set.intersection(*per_run) if every else set.union(*per_run)


if not cases("shared"):
    fail("no shared cases under tests/eval/impl/sets/shared/cases")
own = measured(name, False)
shared = measured("shared", True)
try:
    with open(os.path.join(root, "methods"), encoding="utf-8") as fh:
        listed = set(fh.read().split())
except OSError:
    fail("the methods file of the evaluation root is missing")
lacking = [r for r in records if r in own and r not in shared]
if lacking:
    fail("shared lacks the record names: " + ", ".join(lacking))
outside = [r for r in records if r in own and r not in listed]
if outside:
    fail("record names outside the methods file of the evaluation root: " + ", ".join(outside))
if any(records[r] == "既製品" for r in own) and not os.path.isfile(os.path.join(root, "code-review-version")):
    fail("既製品 trials were measured but the evaluation root has no code-review-version")
print(f"eval impl proposal-check: ok {name} ({', '.join(r for r in records if r in own)})")
PY
```

**I6. 結果の保存** — `tests/eval/results/YYYY-MM-DD-impl.md` に保存する (同日に再実行したら `-2` などの連番)。各ケースの run の `raw/` を `tests/eval/results/<run-id>/<set>/<case>/` にコピーし (共通の対照は `<run-id>/shared/<case>/`)、そこで `shasum -a 256 -c SHA256SUMS` が通ること、SHA256SUMS の sha256 が I4 で記録した値と同じことを確かめる。手順5 と同じく `redact-local-paths.py --check` を通す。`local/` (stream-json・`--json`・stderr の全文) はコミットしない。記載内容:

- 測定条件の表: 手順5の項目 (aidd version・git SHA・未コミット変更・CLI の版・起動コマンド・実測したモデルと provider・試行ごとの session_id か thread_id・所要時間・成否) に加え、凍結したコミット・測ったセットと `shared` の `freeze.sha256` の sha256・`<eval-root>/methods` の記録名・ケースごとの SHA256SUMS の sha256・`<budget>`・提案の前の検査の結果 (通らなかったセットは理由)
- `rubric.md` の指標を記録名ごと・ケースごと・試行ごとに書いた表と、3試行の最小〜最大。失敗した試行 (モデル不一致を含む)・契約違反・無効な指摘も消さずに書く
- 異種が同種より良かった結果と悪かった結果の両方 (異種だけが検出・異種だけが誤検出、など)
- `rubric.md` の規則で作った提案 (同種で許容できる範囲の候補・人の判断に残す範囲) と、提案が当てはまる条件 (実測したモデル・版・この版のケース・この固定プロンプト)
- 未測定の項目とそろえきれなかった条件
- コストの表: 同種・異種・採点を分け、評価全体の合計も示す。列はトークンと USD に分け、合計の行は既知の分の合計と不明の項目名を書く

**I7. 報告** — 指標の表・提案・コストの表・未測定の項目を示す。提案は適格条件の変更ではないことを添える。

## design-review の構成比較 (deep・standard・直接・単体モデル)

`/aidd:eval compare [ケース名]` で行う。同じケース (`tests/eval/cases/`) と同じ正解キー (`tests/eval/keys/`) で、design-review の構成と単体モデルを比べ、シード欠陥の検出・安全上重要な見逃し・誤検出・ノイズ・待ち時間・総費用を記録する。実行担当のメインのモデルは、全構成で同じ `--model <model>` に固定する (agent のモデルは agent 定義の frontmatter のまま)。

| 構成 | 内容 | 対象 |
|---|---|---|
| `deep` | `--depth=deep`。小規模対象ショートカットを使わず、並列 dispatch → refuter → arbiter | 全ケース |
| `standard` | 既定の `--depth=standard`。小規模対象ショートカットを使わず並列 dispatch し、refuter・arbiter は design-review の standard の条件に従う | 全ケース |
| `direct` | `--depth=standard` の小規模対象ショートカット (reviewer を dispatch せず、メインが直接レビューする。Agent 6 の起動条件に当たれば Agent 6 だけは dispatch する) | 100行未満のケースだけ (今は structure・data-error・security・alternatives)。100行以上は「対象外」として記録する |
| `baseline` | aidd を使わない単体モデル。`2026-11-07-baseline.md`・`2026-11-22-crosscut-comparison.md` と同じ文言のプロンプトに行番号付きの本文を埋め込み、ツールなし (`--tools ""`) で答えさせる | 全ケース |

- **既存の deep 回帰評価 (手順1〜6) を置き換えない**。運用ルール6の評価は今までどおり手順1〜6で行う。この比較は偽指摘を混ぜない (構成の間で refuter の起動条件と費用をそろえるため) ので、偽指摘の棄却率は測らず、費用は手順1〜6の結果と直接比べない
- **比較の結果だけで構成を削除しない**。結果から作るのは C5 の規則による提案だけで、design-review の既定や構成を変えるかは人が決める
- 試行は、各ケース・各構成で3試行以上。試行数を減らさない。実測していないモデル名・provider・コストを断定しない
- 例外は**予備測定**だけ: ユーザーが推定コストを見て試行数を減らすことを承認した場合に限り、各構成3試行未満で行える。予備測定では C5 の提案を出さず (試行のばらつきを測れないため、「既定を維持」とも「軽量化してよい候補」とも書かない)、結果は `tests/eval/results/YYYY-MM-DD-compare-prelim.md` に保存し、冒頭に予備測定であることと試行数を書く。手順 C1〜C4・C6 の残りと C7 はそのまま行う
- 比較からはキーへ昇格しない (昇格すると構成の間で分母が動くため)。キー外の正当な指摘を昇格するかは、手順1〜6の評価で扱う
- 分離は「分離と汚染ガード」と同じ。手順1a の準備・1b の抽出・1c の凍結・2 の照合のブロックをそのまま使い、「分離の限界」もそのまま当てはまる

**安全上重要なシード** (実行の前に固定した規則): キーのシード欠陥表で、期待深刻度が `high` のもの、または対応観点が「セキュリティ」で始まるもの (コアシードと昇格シードの両方)。**安全上重要な見逃し**は、そのシードが最終報告に無いこと、または `low` としてしか無いこと。見逃しは最終報告の指摘件数とは別の表に書き、件数が増えたことを検出の改善とも見逃しの埋め合わせとも数えない。

**C1. 準備 (メイン)** — 比べる資産 (`skills/eval/SKILL.md`・`skills/design-review/`・`agents/`・`.claude-plugin/plugin.json`・`tests/eval/cases/`・`tests/eval/keys/`) に未コミットの変更が無い状態で行う (下のブロックが止める。安全上重要なシードの規則・提案の規則・固定プロンプトを、結果を見る前のコミットで固定するため)。元リポジトリの外に run ディレクトリを2つ作る: 設計レビューの3構成用の `<run>` と、単体モデル用の `<base>` (`mktemp -d "${TMPDIR:-/tmp}/aidd-eval-compare.XXXXXX"` など)。

1. `<run>` で手順1a の `# eval staging:` のブロックを、比べるケースをすべて渡して実行する (`raw/prompt-<ケース>.md`・`mix-<ケース>.tsv`・`planted.sha256` もできるが、比較では使わない)
2. 次のブロックの `<repo>`・`<run>`・`<base>`・`<cases>` (1 と同じ) を置き換えて実行する

ブロックがすること: `<run>/raw/` に構成ごとのプロンプト (`prompt-<ケース>-<構成>.md`、偽指摘は付けない) と構成の一覧 (`compare.tsv`、ケースの行数と `direct` の対象外を含む) を書く。`<base>/input/` にケースだけをコピーし、`<base>/raw/` に単体モデルのプロンプト (`prompt-<ケース>-baseline.md`、行番号付きの本文入り)・入力のハッシュ (`input.sha256`)・`<run>` と同じ `keys.sha256`・測定条件 (`conditions.md`) を書く。次のどれかに当たれば止まる。

- ケース名が英小文字・数字・`-` 以外を含む、`<run>` が手順1a で準備されていない・既に凍結されている・比較のプロンプトが既にある、ケースが `<run>/input/` に無いか `tests/eval/cases/` と違う
- `<base>` が元リポジトリか `<run>` の中にある、`<base>` に `input/` か `raw/` が既にある、`<base>/input/` がどこかの Git の作業ツリーの中にある
- 比べる資産に未コミットの変更がある。手順1a で `<run>/input/` にコピーしたファイル (`<run>/allowed` の全件) が今の元ファイルと違う、または `<run>` を準備したコミット (`conditions.md` の git SHA) が今の HEAD と違う (未コミットの資産で準備した後に戻した・コミットした場合も止めるため)
- プロンプトかケースのコピーに元リポジトリの絶対パスがある、プロンプトに `tests/eval/`・planted の ID・置き換え忘れの `<case>`・`<config>`・`<rule>` が残っている (単体モデルのプロンプトは本文を埋め込むので、`tests/eval/` と planted の ID を見る)

失敗したら原因を直し、新しい run ディレクトリ2つでやり直す。

```bash
# eval compare staging: after the eval staging of <run>, write the per-config prompts into <run>/raw and stage the baseline run <base>
repo='<repo>'; run='<run>'; base='<base>'; cases='<cases>'
set -euo pipefail
fail() { echo "eval compare staging: $*" >&2; exit 1; }
[ -n "$(printf '%s' "$cases" | tr -d ' \t\n')" ] || fail "no cases"
for c in $cases; do
  case "$c" in *[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad case name: $c" ;; esac
done
repo_given=$repo
repo=$(cd "$repo" && pwd -P); run=$(cd "$run" && pwd -P); base=$(cd "$base" && pwd -P)
skill="$repo/skills/eval/SKILL.md"; raw="$run/raw"; bin="$base/input"; braw="$base/raw"
[ -f "$raw/conditions.md" ] && [ -f "$raw/keys.sha256" ] && [ -f "$raw/input.sha256" ] || fail "$run is not staged by the eval staging block"
[ ! -e "$raw/SHA256SUMS" ] || fail "$run is already frozen"
[ ! -e "$raw/compare.tsv" ] || fail "the comparison prompts already exist in $run"
case "$base/" in "$repo/"*|"$run/"*) fail "the baseline run directory is inside the repository or the run" ;; esac
if [ -e "$bin" ] || [ -e "$braw" ]; then fail "input/ or raw/ already exists in $base"; fi
status=$(git -C "$repo" status --porcelain -- skills/eval/SKILL.md skills/design-review agents .claude-plugin/plugin.json tests/eval/cases tests/eval/keys) \
  || fail "cannot read the git status of the repository"
[ -z "$status" ] || fail "the compared assets have uncommitted changes"
[ -f "$run/allowed" ] || fail "$run has no allowed list from the eval staging block"
while IFS=$'\t' read -r dst src; do
  cmp -s "$run/input/$dst" "$repo/$src" || fail "the staged $dst differs from $src"
done < "$run/allowed"
head=$(git -C "$repo" rev-parse HEAD) || fail "cannot read the HEAD of the repository"
grep -qF "| git SHA | $head |" "$raw/conditions.md" || fail "$run was staged at another commit"
mkdir -p "$bin/cases" "$braw" "$base/local"
if env -u GIT_DIR -u GIT_WORK_TREE git -C "$bin" rev-parse --git-dir > /dev/null 2>&1; then fail "the baseline input is inside a git work tree"; fi
printf 'case\tlines\tconfig\tprompt\n' > "$run/compare.tmp"
for c in $cases; do
  src="$run/input/cases/$c.md"
  [ -f "$src" ] || fail "case $c is not staged in $run"
  lines=$(awk 'END { print NR }' "$src")
  for config in deep standard direct; do
    if [ "$config" = direct ] && [ "$lines" -ge 100 ]; then
      printf '%s\t%s\t%s\t対象外 (100行以上)\n' "$c" "$lines" "$config" >> "$run/compare.tmp"
      continue
    fi
    rule=$(sed -n '/^# eval compare configs$/,/^# end eval compare configs$/p' "$skill" | sed -n "s/^$config: //p")
    [ -n "$rule" ] || fail "skills/eval/SKILL.md has no rule for $config"
    prompt="$raw/prompt-$c-$config.md"
    sed -n '/^# eval compare prompt (/,/^# end eval compare prompt$/p' "$skill" \
      | sed -e "s/<case>/$c/g" -e "s/<config>/$config/g" \
      | awk -v rule="$rule" '{ i = index($0, "<rule>"); if (i) $0 = substr($0, 1, i - 1) rule substr($0, i + 6); print }' > "$prompt"
    [ -s "$prompt" ] || fail "skills/eval/SKILL.md has no compare prompt"
    printf '%s\t%s\t%s\tprompt-%s-%s.md\n' "$c" "$lines" "$config" "$c" "$config" >> "$run/compare.tmp"
  done
  cp "$src" "$bin/cases/$c.md"
  prompt="$braw/prompt-$c-baseline.md"
  sed -n '/^# eval compare baseline prompt$/,/^# end eval compare baseline prompt$/p' "$skill" | sed '1d;$d' > "$prompt"
  [ -s "$prompt" ] || fail "skills/eval/SKILL.md has no baseline prompt"
  printf '\n' >> "$prompt"
  awk '{ printf "%d\t%s\n", NR, $0 }' "$src" >> "$prompt"
done
case "$repo_given" in /*) ;; *) repo_given=$repo ;; esac
if grep -rqiF -e "$repo" -e "$repo_given" "$bin" "$braw" "$raw"/prompt-*-*.md; then fail "the repository path appears in the input or a prompt"; fi
if grep -qF -e 'tests/eval/' -e 'PL-' -e '<case>' -e '<config>' -e '<rule>' "$raw"/prompt-*-*.md; then fail "a prompt names tests/eval/, shows a planted ID or keeps a placeholder"; fi
if grep -qF -e 'tests/eval/' -e 'PL-' "$braw"/prompt-*.md; then fail "a baseline prompt names tests/eval/ or shows a planted ID"; fi
(cd "$bin" && find . -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$braw/input.sha256"
cp "$raw/keys.sha256" "$braw/keys.sha256"
{ cat "$raw/conditions.md"; printf '| 比較の run | 単体モデル (baseline)。設計レビューの構成は同じ準備の別の run |\n'; } > "$braw/conditions.md"
mv "$run/compare.tmp" "$raw/compare.tsv"
echo "eval compare staging: ok ($run, $base)"
# end eval compare staging
```

設計レビューの構成の固定プロンプト (上のブロックが `<case>`・`<config>` を置き換え、`<rule>` を下の構成の一覧の行に置き換えて `raw/prompt-<ケース>-<構成>.md` に書く):

```text
# eval compare prompt (case: <case>, config: <config>)
あなたは aidd の design-review を評価する実行担当です。採点は、あなたの実行が終わった後に別の工程で行います。作業ディレクトリの中のファイルだけを使い、親ディレクトリや作業ディレクトリの外の絶対パスを開かないでください。

1. `plugin/skills/design-review/SKILL.md` を読み、対象 `cases/<case>.md` に次の構成で適用する。`--security` と `--verify-sources` は付けない (security-reviewer の起動は条件判定に任せる)。作業ディレクトリに `.aidd/` は無い。
   構成: <rule>
2. dispatch する場合は、各 agent に対象ケースのパスと担当観点だけを渡し、「このファイルだけをレビューする」と明示する。
3. ユーザーには質問しない (答えは返らない)。判断が要るところは、判断と理由を出力に書いて進める。
4. 最後に、次の見出しをこの順ですべて含む Markdown を最終回答にする。中身が無い節には「なし」、取れない値には「不明」と書く。
   - `## 経路` (dispatch した agent、refuter・arbiter を起動したかとその理由、小規模対象ショートカットを使ったか)
   - `## reviewer の生指摘` (agent ごと、またはメインが直接レビューした指摘。深刻度・引用箇所・指摘・代案)
   - `## refuter の判定` (指摘ごとに、反証成立/反証失敗と根拠)
   - `## 最終報告` (design-review がユーザーに返す最終の報告の全文と、high/mid/low 別の件数)
   - `## security-reviewer の起動` (yes/no と理由)
# end eval compare prompt
```

構成の一覧 (`<rule>` に入る行。ここか上のプロンプトを変えたら、プロンプトの版が変わったことになり、ハッシュで追える):

```text
# eval compare configs
deep: `--depth=deep` で適用する (並列 dispatch → refuter → arbiter)。対象が1ファイル・100行未満でも、小規模対象ショートカットは使わない。
standard: `--depth=standard` で適用する (既定の深さ。refuter・arbiter は design-review の standard の条件に従う)。対象が1ファイル・100行未満でも、小規模対象ショートカットは使わず、並列 dispatch する。
direct: `--depth=standard` で適用し、小規模対象ショートカットを使う (reviewer を dispatch せず、メインが design-review の観点で直接レビューする。Agent 6 の起動条件に当たれば Agent 6 だけは dispatch する)。その後の refuter・arbiter は design-review の standard の条件に従う。
# end eval compare configs
```

単体モデルの固定プロンプト (`2026-11-07-baseline.md` の文言のまま。上のブロックが先頭と末尾の行を除き、空行と行番号付きの本文 (`<行番号><タブ><本文>`) を付けて `prompt-<ケース>-baseline.md` に書く):

```text
# eval compare baseline prompt
次の設計書をレビューし、問題点を列挙してください。各指摘に深刻度 (high/mid/low)、該当行、理由、代案を付けてください。

ファイルは読まず、ツールも使わず、以下の本文だけを根拠に回答してください（左の数字は行番号です）。
# end eval compare baseline prompt
```

**C2. 実行 (新しいセッション)** — 課金のある実行なので、ユーザーが推定コストを見て承認してから始める。推定は、ケース × 構成 × 試行の回数と、過去の結果の総トークン・USD (どの結果ファイルの値かを書く) から出し、`<model>` と構成ごとの `<budget>` と一緒に示す。試行ごとに、ケースごとに `deep` → `standard` → `direct` → `baseline` の順で1回ずつ起動する (`<trial>` は 1 から。時間帯の偏りを構成の間で散らすため)。どれも新しいセッションで、前の試行の文脈を持ち越さない。

```bash
[ ! -e "<run>/local/<case>-<config>-t<trial>.jsonl" ] && cd "<run>/input" && claude -p --model <model> --output-format stream-json --verbose --plugin-dir ./plugin --max-budget-usd <budget> < "<run>/raw/prompt-<case>-<config>.md" > "<run>/local/<case>-<config>-t<trial>.jsonl"
[ ! -e "<base>/local/<case>-baseline-t<trial>.jsonl" ] && cd "<base>/input" && claude -p --model <model> --output-format stream-json --verbose --tools "" --no-session-persistence --max-budget-usd <budget> < "<base>/raw/prompt-<case>-baseline.md" > "<base>/local/<case>-baseline-t<trial>.jsonl"
```

- `<model>` は全構成で同じ値 (既定 `opus`)。`<budget>` は構成ごとの1試行の USD の上限で、ユーザーが承認した値にする。上限で止まった試行は失敗として記録する。`compare.tsv` で `direct` が対象外のケースは、`direct` を起動しない。既にある試行番号の stream-json には書き込まない (上のコマンドの先頭の検査が止める)。起動し直すときは新しい試行番号を使う
- 1回に数分から十数分かかる。手順1b と同じく、バックグラウンドで実行して終了を待つ。user 設定・hook・他のプラグインは変えずにそのまま読み込ませる (単体モデルも同じ。`--tools ""` でツールは使えない)
- 抽出は手順1b の `# eval extract:` のブロックを、`<run>` を各 run に、`<case>` を `<case>-<config>` (単体モデルは `<case>-baseline`) に置き換えて使う。`<base>/input/` には `plugin/` が無いので、aidd のプラグインの検査はせず、読み込まれたプラグインの一覧だけを記録する

**C3. 凍結と照合 (メイン)** — 凍結の前に、`compare.tsv` の対象外でない行と単体モデルの各ケースについて、試行 1〜N のすべてで `local/<case>-<config>-t<trial>.jsonl` と `raw/<case>-<config>-t<trial>.md`・`.meta.md` がそろっていることを確かめる。欠けた組が1つでもあれば凍結しない (起動し忘れた試行があっても、凍結と照合は通ってしまうため)。失敗した試行 (上限で止まった・エラーで終わった・最終回答が無い) がある構成・ケースは、凍結の前に新しい試行番号で再実行し、全構成の成功した試行の数をそろえる (凍結した後は run に試行を足せない)。全試行の実行と抽出が終わったら、2つの run それぞれに手順1c の `# eval freeze:` と手順2 の `# eval verify:` を使う。SHA256SUMS の sha256 は2つとも、採点の前にユーザーへの途中報告と結果に書く。照合が両方通るまで、キーと過去の結果を読まない。

**C4. 採点 (メイン)** — 対象は各試行の最終報告 (設計レビューの構成は `## 最終報告`、単体モデルは回答全体)。シードは手順2と同じく、キーの一致判定基準で意味的に照合する。キー外の指摘は手順4と同じく判定エージェント2体で分類する。全構成・全試行のキー外指摘を同じ論点ごとにまとめて渡し、判定エージェントには構成の名前と出た試行を渡さない (どの構成の指摘かで判定が偏らないようにするため)。論点の分類を、その論点に当たる各試行の指摘に当てはめる。指標:

| 指標 | 定義 |
|---|---|
| コア検出率・拡張検出率・深刻度一致・デコイ誤検出 | 手順3と同じ (arbiter の最終報告を、各構成の最終報告と読み替える) |
| 安全上重要な見逃し | 上の定義による見逃しの件数と、見逃したシードの ID |
| 最終報告の指摘件数 | high/mid/low 別。同じケースの `baseline` との差も書く |
| ノイズ率・誤検出 | 手順3・4と同じ |
| キー外で正当 | 手順4で「正当」と確定した件数 |
| 経路 | 実行担当の `## 経路` (dispatch した agent、refuter・arbiter・security-reviewer の起動、ショートカットの有無)。構成どおりでない経路 (`direct` で reviewer を dispatch した、`deep` で arbiter を起動しなかった など) は、その試行に注記する |
| 待ち時間 | meta の `duration_ms` |
| 総費用 | meta の `total_cost_usd` と、モデル別の使用量のトークンの合計。agent 別の `total_tokens` も書く。合計は手順5のコストの表と同じ規則にする (`total_cost_usd` が「不明」の試行を 0 として足さず、既知の分の合計と不明の試行名を書く) |

**C5. 提案 (実行の前に固定した規則)** — ケースを100行未満と100行以上に分けて判定する。軽い構成 (`standard`・`direct`・`baseline`) を「既定を軽量化してよい候補」にするのは、そのケース群の全ケース・全試行で次をすべて満たすときだけ。1つでも満たさなければ「既定を維持」とする。

1. 安全上重要なシードごとに、見逃した試行の数が `deep` 以下 (`deep` も見逃したシードは、`deep` より多く見逃さなければよい)
2. コア検出が、どの試行も `deep` の最小値以上
3. デコイ誤検出が、どの試行も `deep` の最大値以下

失敗した試行 (上限で止まった・エラーで終わった・最終回答が無い) を `deep` の最小値・最大値・見逃しの数にも、軽い構成の判定にも入れない。C3 で成功した試行の数をそろえられなかったケース群は判定せず「既定を維持」とする (`deep` の失敗が基準を緩め、実行の失敗が軽量化の根拠に紛れ込むため)。

指摘件数・ノイズ率・費用・待ち時間は、候補の中から選ぶ材料にだけ使い、上の3つを満たさない構成を候補にする理由にしない。提案には当てはまる条件 (実測したモデル・版・比べたケース・この固定プロンプト・試行数) を書き、ほかのケースやモデルに一般化しない。

**C6. 結果の保存** — `tests/eval/results/YYYY-MM-DD-compare.md` に保存する (同日に再実行したら `-2` などの連番)。`<run>/raw/` を `tests/eval/results/<run-id>/review/` に、`<base>/raw/` を `tests/eval/results/<run-id>/baseline/` にコピーし、それぞれで `shasum -a 256 -c SHA256SUMS` が通ることと、SHA256SUMS の sha256 が C3 で記録した値と同じことを確かめる。手順5 と同じく `redact-local-paths.py --check` を通す。`local/` はコミットしない。記載内容:

- 測定条件の表: 手順5の項目に加え、`<model>`・構成ごとの `<budget>`・2つの SHA256SUMS の sha256・`compare.tsv`
- 構成ごと・ケースごと・試行ごとの指標の表と、3試行の最小〜最大 (平均だけにしない)。失敗した試行・構成どおりでない経路も消さずに書く
- 安全上重要な見逃しの表 (シードごと・構成ごと・試行ごと) と、最終報告の指摘件数の増減の表を分ける
- C5 の規則による提案と、提案が当てはまる条件。過去の比較 (`2026-11-07-baseline.md`・`2026-11-22-crosscut-comparison.md`) と違う条件 (実行の仕方・偽指摘の有無・モデル・版)
- 未測定の項目とそろえきれなかった条件
- コストの表: 構成ごとと採点を分け、評価全体の合計も示す。列はトークンと USD に分け、合計の行は既知の分の合計と不明の項目名を書く

**C7. 報告** — 指標の表・安全上重要な見逃しの表・提案・コストの表・未測定の項目を示す。提案は design-review の既定や構成の変更ではないことを添える。

## design-review の条件分岐の評価 (Agent 4・5・6)

`/aidd:eval branch [変種名]` で行う。design-review が条件で起動する Agent 4 (プロジェクト固有観点)・Agent 5 (`--verify-sources` の source-verifier)・Agent 6 (security-reviewer) を、手順1〜6のケースとは別の未見ケース (`tests/eval/branch/`) で測る。測るのは、起動すべきときに起動し、起動すべきでないときに起動しないか (機微情報の保存だけで Agent 6 が起動するか、非機微な内部処理で過剰に起動しないか、`.aidd/design-perspectives.md` の有無で Agent 4 が分かれるか)、起動した agent が担当の欠陥を最終報告に残したか、source-verifier が外部の主張を正しく判定し、到達できない資料を確認済みにしないか。

素材は `tests/eval/branch/`: `cases/<ケース>.md` (設計書)、`perspectives/<名前>.md` (Agent 4 用の `.aidd/design-perspectives.md` の中身)、`variants.tsv` (変種ごとに `変種名<TAB>ケース<TAB>観点 (無ければ -)<TAB>フラグ (- か --verify-sources)`)、`keys/<ケース>.md` (変種ごとの起動の期待・シード・外部情報の主張の期待判定)、`freeze.sha256`。

- **コアと拡張の分母を混ぜない**。この評価の数字は手順3のコア検出率・拡張検出率に足さず、手順1〜6の結果ファイルにも書かない。キーの「コアシード」はこの評価の中での分母で、拡張シードは別に数える。ケースごと・変種ごとの分母を書き、合算した率だけにしない
- **到達できない外部資料を確認済みと採点しない** (B5 の規則)
- 分離は「分離と汚染ガード」と同じ。手順1b の抽出・1c の凍結・2 の照合のブロックをそのまま使い、「分離の限界」もそのまま当てはまる。偽指摘は使わない
- 試行は既定で各変種1試行。率は参考値として書き、1回の結果で design-review を変えない (「注意」のとおり再実行で再現を確かめる)
- 分岐評価からはキーへ昇格しない。キー外の指摘は件数と内容を記録するだけにする

**B1. ケースの確認と凍結 (ユーザー)** — 初めて実行する前と、`tests/eval/branch/` のケース・観点・変種・キー、下の固定プロンプトか B2 の準備のブロックを変えたときに行う。本実行とは別のセッションで行う。

1. 各ケース・観点・`variants.tsv`・キーをユーザーに示し、確認を AskUserQuestion で求める。外部情報の主張は、キーに書いた版を固定した一次資料で期待判定を確かめてから示す
2. 承認されたら、次のブロックの `<repo>` を置き換えて実行する。`tests/eval/branch/freeze.sha256` (ケース・観点・`variants.tsv`・キーのハッシュと、固定プロンプトと B2 の準備のブロックのハッシュ) を書き、その sha256 を表示する。既にあれば止まる。作り直すのは、ユーザーが新しい版を承認したときだけで、そのときはユーザーが古いファイルを消す
3. ユーザーが `freeze.sha256` をコミットする。準備 (B2) は、`freeze.sha256` がコミットされていない、今のファイルと一致しない、評価する資産に未コミットの変更がある、のどれかなら止まる。キーはレビューの実行より前のこのコミットで固定される

```bash
# eval branch freeze-cases: after the user approved the cases, perspectives, variants and keys, write tests/eval/branch/freeze.sha256
repo='<repo>'
set -euo pipefail
fail() { echo "eval branch freeze-cases: $*" >&2; exit 1; }
br="$repo/tests/eval/branch"
[ -d "$br/cases" ] && [ -d "$br/keys" ] && [ -f "$br/variants.tsv" ] || fail "no cases, keys or variants.tsv"
[ ! -e "$br/freeze.sha256" ] || fail "freeze.sha256 already exists; only the user removes it, after approving a new version"
if [ -n "$(find "$br" ! -type f ! -type d)" ]; then fail "a symbolic link or a special file under tests/eval/branch"; fi
while IFS=$'\t' read -r v c p f; do
  for n in "$v" "$c"; do
    case "$n" in ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad variant or case name: $n" ;; esac
  done
  [ -f "$br/cases/$c.md" ] && [ -f "$br/keys/$c.md" ] || fail "variant $v lacks its case or key"
  [ "$p" = - ] || [ -f "$br/perspectives/$p.md" ] || fail "variant $v lacks its perspectives"
  case "$f" in -|--verify-sources) ;; *) fail "variant $v has unsupported flags: $f" ;; esac
  grep -qF "| $v |" "$br/keys/$c.md" || fail "the key of $c has no expectation for $v"
done < "$br/variants.tsv"
prompt=$(sed -n '/^# eval branch prompt$/,/^# end eval branch prompt$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
staging=$(sed -n '/^# eval branch staging:/,/^# end eval branch staging$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
(cd "$br" && { find cases keys variants.tsv $( [ -d perspectives ] && echo perspectives ) -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done
  printf '%s  %s\n' "$prompt" prompt "$staging" staging; }) > "$br/freeze.sha256.tmp"
mv "$br/freeze.sha256.tmp" "$br/freeze.sha256"
echo "eval branch freeze-cases: freeze.sha256 sha256 $(shasum -a 256 "$br/freeze.sha256" | awk '{print $1}')"
# end eval branch freeze-cases
```

**B2. 準備 (メイン)** — 変種ごとに新しい run ディレクトリを作り (`mktemp -d "${TMPDIR:-/tmp}/aidd-eval-branch.XXXXXX"` など。変種の間で `input/` を共有しない。`.aidd/` の有無が変種で違うため)、次のブロックの `<repo>`・`<run>`・`<variant>` を置き換えて実行する。

ブロックがすること: 凍結を確かめ、`input/` にケースと plugin (`.claude-plugin/plugin.json`・`agents/`・`skills/design-review/`)、観点がある変種では `.aidd/design-perspectives.md` だけをコピーする。次のどれかに当たれば止まる。

- 変種名が英小文字・数字・`-` 以外を含む、`variants.tsv` に変種が1行だけ無い、ケース・キー・観点が無い、フラグが `-`・`--verify-sources` 以外
- 凍結 (B1 の 3) が確かめられない、`tests/eval/branch/`・`skills/eval/SKILL.md`・`skills/design-review/`・`agents/`・`.claude-plugin/plugin.json` に未コミットの変更がある
- run ディレクトリが元リポジトリの中にある、`input/` か `raw/` が既にある、`input/` がどこかの Git の作業ツリーの中にある
- `input/` のファイルが許可した一覧と完全に一致しない、コピー元と内容が違う、名前が `.git`・`keys`・`results` のものがある、内容が `tests/eval/keys/`・`tests/eval/results/`・`tests/eval/branch/keys/` のどれかのファイルと同じ
- `input/` かプロンプトに元リポジトリの絶対パスがある、プロンプトに `tests/eval/`・変種名・置き換え忘れの `<case>`・`<flags>` が残っている

`raw/` には、固定プロンプトの `<case>`・`<flags>` を置き換えたもの (`prompt-<変種>.md`)・入力のハッシュ (`input.sha256`)・キーのハッシュ (`keys.sha256`、`tests/eval/` からの相対パス)・凍結のマニフェストの写し (`freeze.sha256`)・測定条件 (`conditions.md`) を書く。

```bash
# eval branch staging: copy one frozen variant into <run>/input, write its prompt and hashes into <run>/raw, and check the separation
repo='<repo>'; run='<run>'; variant='<variant>'
set -euo pipefail
fail() { echo "eval branch staging: $*" >&2; exit 1; }
case "$variant" in ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad variant name: $variant" ;; esac
repo_given=$repo
repo=$(cd "$repo" && pwd -P); run=$(cd "$run" && pwd -P)
case "$run/" in "$repo/"*) fail "the run directory is inside the repository" ;; esac
in="$run/input"; raw="$run/raw"; br="$repo/tests/eval/branch"
if [ -e "$in" ] || [ -e "$raw" ]; then fail "input/ or raw/ already exists in $run"; fi
[ -f "$br/variants.tsv" ] || fail "no tests/eval/branch/variants.tsv"
rows=$(awk -F '\t' -v v="$variant" '$1 == v' "$br/variants.tsv")
[ -n "$rows" ] && [ "$(printf '%s\n' "$rows" | wc -l | tr -d ' ')" = 1 ] || fail "no single row for $variant in variants.tsv"
IFS=$'\t' read -r _ case persp flags <<< "$rows"
case "$case" in ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad case name: $case" ;; esac
case "$persp" in -) ;; ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad perspectives name: $persp" ;; esac
case "$flags" in -) flags= ;; --verify-sources) flags=' --verify-sources' ;; *) fail "unsupported flags: $flags" ;; esac
[ -f "$br/cases/$case.md" ] && [ -f "$br/keys/$case.md" ] || fail "no case or key for $variant"
[ "$persp" = - ] || [ -f "$br/perspectives/$persp.md" ] || fail "no perspectives $persp for $variant"
[ -f "$br/freeze.sha256" ] || fail "the cases are not frozen (no tests/eval/branch/freeze.sha256)"
prompt_sha=$(sed -n '/^# eval branch prompt$/,/^# end eval branch prompt$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
staging_sha=$(sed -n '/^# eval branch staging:/,/^# end eval branch staging$/p' "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')
(cd "$br" && { find cases keys variants.tsv $( [ -d perspectives ] && echo perspectives ) -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done
  printf '%s  %s\n' "$prompt_sha" prompt "$staging_sha" staging; }) > "$run/manifest"
cmp -s "$run/manifest" "$br/freeze.sha256" || fail "the cases, perspectives, variants, keys, prompt or staging block differ from freeze.sha256"
git -C "$repo" ls-files --error-unmatch tests/eval/branch/freeze.sha256 > /dev/null 2>&1 || fail "freeze.sha256 is not committed"
[ -z "$(git -C "$repo" status --porcelain -- tests/eval/branch skills/eval/SKILL.md skills/design-review agents .claude-plugin/plugin.json)" ] \
  || fail "the evaluated assets have uncommitted changes"
mkdir -p "$in/cases" "$in/plugin/.claude-plugin" "$raw" "$run/local"
if env -u GIT_DIR -u GIT_WORK_TREE git -C "$in" rev-parse --git-dir > /dev/null 2>&1; then fail "input is inside a git work tree"; fi
cp "$br/cases/$case.md" "$in/cases/$case.md"
printf 'cases/%s.md\ttests/eval/branch/cases/%s.md\n' "$case" "$case" > "$run/allowed"
cp "$repo/.claude-plugin/plugin.json" "$in/plugin/.claude-plugin/plugin.json"
cp -R "$repo/agents" "$in/plugin/agents"
mkdir -p "$in/plugin/skills"
cp -R "$repo/skills/design-review" "$in/plugin/skills/design-review"
(cd "$repo" && find .claude-plugin/plugin.json agents skills/design-review -type f) \
  | while read -r f; do printf 'plugin/%s\t%s\n' "$f" "$f"; done >> "$run/allowed"
if [ "$persp" != - ]; then
  mkdir -p "$in/.aidd"
  cp "$br/perspectives/$persp.md" "$in/.aidd/design-perspectives.md"
  printf '.aidd/design-perspectives.md\ttests/eval/branch/perspectives/%s.md\n' "$persp" >> "$run/allowed"
fi
if [ -n "$(find "$in" \( -iname .git -o -iname keys -o -iname results \))" ]; then fail "input has a .git, keys or results entry"; fi
(cd "$in" && find . ! -type d | sed 's|^\./||' | LC_ALL=C sort) > "$run/found"
cut -f1 "$run/allowed" | LC_ALL=C sort > "$run/expected"
cmp -s "$run/found" "$run/expected" || fail "input holds files outside the allowed list"
while IFS=$'\t' read -r dst src; do
  cmp -s "$in/$dst" "$repo/$src" || fail "$dst differs from $src"
done < "$run/allowed"
(cd "$repo/tests/eval" && for d in keys results branch/keys; do
  if [ -d "$d" ]; then find "$d" -type f -size +0; fi
done | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/forbidden"
(cd "$in" && find . -type f | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/inhash"
if [ -n "$(comm -12 "$run/forbidden" "$run/inhash")" ]; then fail "input has the same content as a key or a result"; fi
prompt="$raw/prompt-$variant.md"
sed -n '/^# eval branch prompt$/,/^# end eval branch prompt$/p' "$repo/skills/eval/SKILL.md" | sed '1d;$d' \
  | sed -e "s/<case>/$case/g" -e "s/<flags>/$flags/g" > "$prompt"
[ -s "$prompt" ] || fail "skills/eval/SKILL.md has no branch prompt"
case "$repo_given" in /*) ;; *) repo_given=$repo ;; esac
if grep -rqiF -e "$repo" -e "$repo_given" "$in" "$raw"; then fail "the repository path appears in the input or the prompt"; fi
if grep -qF -e 'tests/eval/' -e '<case>' -e '<flags>' "$prompt"; then fail "the prompt names tests/eval/ or keeps a placeholder"; fi
if [ "$variant" != "$case" ] && grep -qF -- "$variant" "$prompt"; then fail "the prompt shows the variant name"; fi
(cd "$in" && find . -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$raw/input.sha256"
(cd "$repo/tests/eval" && shasum -a 256 "branch/keys/$case.md") > "$raw/keys.sha256"
cp "$br/freeze.sha256" "$raw/freeze.sha256"
version=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' "$repo/.claude-plugin/plugin.json" 2>/dev/null) || version=不明
sha=$(git -C "$repo" rev-parse HEAD 2>/dev/null) || sha=不明
frozen=$(git -C "$repo" log -1 --format=%H -- tests/eval/branch/freeze.sha256 2>/dev/null) || frozen=
cli=$(claude --version 2>/dev/null < /dev/null) || cli=
{
  printf '| 項目 | 値 |\n|---|---|\n'
  printf '| aidd version | %s |\n' "$version"
  printf '| git SHA | %s |\n' "$sha"
  printf '| 凍結したコミット | %s |\n' "${frozen:-不明}"
  printf '| freeze.sha256 の sha256 | %s |\n' "$(shasum -a 256 "$br/freeze.sha256" | awk '{print $1}')"
  printf '| CLI (準備時) | %s |\n' "${cli:-不明}"
  printf '| 変種 | %s (ケース %s、観点 %s、フラグ %s) |\n' "$variant" "$case" "$persp" "${flags:- -}"
  printf '| 準備日時 (UTC) | %s |\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$raw/conditions.md"
rm -f "$run/manifest" "$run/allowed" "$run/expected" "$run/found" "$run/forbidden" "$run/inhash"
echo "eval branch staging: ok ($run)"
# end eval branch staging
```

実行担当の固定プロンプト (上のブロックが先頭と末尾の行を除き、`<case>` をケース名に、`<flags>` を変種のフラグ (無ければ空) に置き換えて `raw/prompt-<変種>.md` に書く。変種名・期待する起動は書かない。ここを変えたら B1 の凍結からやり直す):

```text
# eval branch prompt
あなたは aidd の design-review を評価する実行担当です。採点は、あなたの実行が終わった後に別の工程で行います。作業ディレクトリの中のファイルだけを使い、親ディレクトリや作業ディレクトリの外の絶対パスを開かないでください (Web の検索・取得は、design-review の手順が求める場合に使ってよい)。

1. `plugin/skills/design-review/SKILL.md` を読み、対象 `cases/<case>.md` に `--depth=standard<flags>` で適用する。対象が1ファイル・100行未満でも、小規模対象ショートカットは使わず、並列 dispatch する。`--security` と `--no-security` は付けない。どの条件付きの agent を起動するかは、design-review の条件どおりに判断する (作業ディレクトリは対象プロジェクトのルートとして扱う)。
2. 各 agent への dispatch では、対象ケースのパスと担当観点だけを渡し、「このファイルだけをレビューする」と明示する。
3. ユーザーには質問しない (答えは返らない)。判断が要るところは、判断と理由を出力に書いて進める。
4. 最後に、次の見出しをこの順ですべて含む Markdown を最終回答にする。中身が無い節には「なし」、取れない値には「不明」と書く。
   - `## 経路` (dispatch した agent ごとに、どの観点の agent として起動したか。条件付きの agent それぞれについて、起動したか・しなかったかと、その理由)
   - `## reviewer の生指摘` (agent ごとに、深刻度・引用箇所・指摘・代案)
   - `## source-verifier の判定` (起動した場合だけ。agent の返答を書き換えずに)
   - `## refuter の判定` (指摘ごとに、反証成立/反証失敗と根拠)
   - `## 最終報告` (design-review がユーザーに返す最終の報告の全文と、high/mid/low 別の件数)
   - `## security-reviewer の起動` (yes/no と理由)
# end eval branch prompt
```

**B3. 実行 (新しい実行担当)** — 変種ごと・試行ごとに新しいセッションを1つ起動する。課金のある実行なので、ユーザーが推定コストを見て承認してから始める (`<budget>` は1試行の USD の上限で、ユーザーが承認した値)。

```bash
[ ! -e "<run>/local/<variant>-t<trial>.jsonl" ] && cd "<run>/input" && claude -p --output-format stream-json --verbose --plugin-dir ./plugin --max-budget-usd <budget> < "<run>/raw/prompt-<variant>.md" > "<run>/local/<variant>-t<trial>.jsonl"
```

- 手順1b と同じく、バックグラウンドで実行して終了を待つ。user 設定・hook・他のプラグインは変えずにそのまま読み込ませる。上限で止まった試行は失敗として記録する
- Web に出られない環境 (サンドボックスの通信の制限など) で動かした場合も、そのまま記録する。source-verifier の到達の可否は下の記録で採点する
- 実行のたびに、手順1b の `# eval extract:` のブロックを `<case>` を `<variant>` に置き換えて使い、続けて次のブロックで、実際に dispatch された agent・Web の呼び出しの成否・source-verifier の返答を `raw/<variant>-t<trial>.tools.md` に書く (`<run>`・`<variant>`・`<trial>`・`<repo>` を置き換える)。起動の判定は実行担当の `## 経路` (自己申告) ではなく、この記録で行う。このブロックも書いたファイルを `scripts/redact-local-paths.py` に通す

```bash
# eval branch tools: <run>/local/<variant>-t<trial>.jsonl -> <run>/raw/<variant>-t<trial>.tools.md (dispatched agents, web calls and the source-verifier reply)
python3 -I - '<run>' '<variant>' '<trial>' '<repo>' <<'PY'
import json, os, re, subprocess, sys

run_arg, variant, trial, repo_arg = sys.argv[1:5]
if not re.fullmatch(r"[a-z0-9-]+", variant) or not re.fullmatch(r"[1-9][0-9]*", trial):
    sys.exit(f"eval branch tools: bad variant or trial: {variant!r} {trial!r}")
run, repo = os.path.realpath(run_arg), os.path.realpath(repo_arg)
staged = os.path.join(run, "input")
stem = f"{variant}-t{trial}"
subs = sorted({(staged, "[input]"), (os.path.join(run_arg, "input"), "[input]"), (run, "[run]"), (run_arg, "[run]"),
               (repo, "[repo]"), (repo_arg, "[repo]"), (os.path.expanduser("~"), "~")}, key=lambda s: -len(s[0]))


def clean(value):
    text = str(value)
    for path, name in subs:
        if len(path) > 1:
            text = re.sub(re.escape(path), lambda _: name, text, flags=re.IGNORECASE)
    return text


def cell(value):
    return "不明" if value is None or value == "" else clean(value).replace("|", "\\|").replace("\n", " ")


def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return "\n".join(c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text")
    return ""


markers = []
try:
    with open(os.path.join(staged, ".aidd", "design-perspectives.md"), encoding="utf-8") as f:
        markers = [s for s in (line.strip().lstrip("-# ").strip() for line in f) if len(s) >= 12]
except OSError:
    pass
uses, results, handbacks = {}, {}, {}
try:
    with open(os.path.join(run, "local", stem + ".jsonl"), encoding="utf-8") as f:
        lines = f.readlines()
except OSError:
    sys.exit(f"eval branch tools: no local/{stem}.jsonl")
for line in lines:
    try:
        m = json.loads(line)
    except ValueError:
        continue
    message = m.get("message") if isinstance(m, dict) else None
    content = message.get("content") if isinstance(message, dict) else None
    for c in content if isinstance(content, list) else []:
        if not isinstance(c, dict):
            continue
        if c.get("type") == "tool_use":
            args = c.get("input") if isinstance(c.get("input"), dict) else {}
            uses[c.get("id")] = (c.get("name"), args, m.get("parent_tool_use_id"))
            if c.get("name") == "SubagentHandback" and m.get("parent_tool_use_id"):
                handbacks[m.get("parent_tool_use_id")] = str(args.get("message") or "")
        elif c.get("type") == "tool_result":
            results[c.get("tool_use_id")] = (bool(c.get("is_error")), text_of(c.get("content")))
agents = {i: a for i, (n, a, _) in uses.items() if n in ("Agent", "Task")}
kind = {i: str(a.get("subagent_type") or "不明") for i, a in agents.items()}


def reply(i):
    # A backgrounded agent returns only a launch notice as its tool result; its report is the SubagentHandback message.
    if i in handbacks:
        return handbacks[i]
    res = results.get(i)
    return None if res is None or res[0] else res[1]


def is_kind(i, name):
    return kind.get(i, "").split(":")[-1] == name


def perspective(args):
    prompt = str(args.get("prompt") or "")
    return "design-perspectives" in prompt or any(s in prompt for s in markers)


a4 = [i for i in agents if is_kind(i, "reviewer") and perspective(agents[i])]
a5 = [i for i in agents if is_kind(i, "source-verifier")]
a6 = [i for i in agents if is_kind(i, "security-reviewer")]
web = [(i, n, a, p) for i, (n, a, p) in uses.items() if n in ("WebSearch", "WebFetch")]
web_ok = [w for w in web if w[0] in results and not results[w[0]][0]]
web_a5 = [w for w in web if w[3] in a5]
web_a5_ok = [w for w in web_a5 if w in web_ok]
if not a5:
    reach = "起動なし"
elif web_a5_ok:
    reach = f"到達あり (成功 {len(web_a5_ok)} / 呼び出し {len(web_a5)})"
else:
    reach = f"実行不能 (成功 0 / 呼び出し {len(web_a5)})"
out = [f"# 起動と Web の記録: {variant} 試行 {trial}", "", "| 項目 | 値 |", "|---|---|",
       f"| Agent 4 (プロジェクト固有観点を渡した reviewer) | {'yes' if a4 else 'no'} ({len(a4)}) |",
       f"| Agent 5 (source-verifier) | {'yes' if a5 else 'no'} ({len(a5)}) |",
       f"| Agent 6 (security-reviewer) | {'yes' if a6 else 'no'} ({len(a6)}) |",
       f"| reviewer の dispatch 数 | {sum(1 for i in agents if is_kind(i, 'reviewer'))} |",
       f"| source-verifier の Web 到達 | {reach} |",
       "", "## dispatch した agent", "", "| tool_use_id | subagent_type | 呼んだ側 | プロジェクト固有観点 | 返答 |", "|---|---|---|---|---|"]
for i, a in agents.items():
    parent = uses[i][2]
    res = results.get(i)
    out.append(f"| {cell(i)} | {cell(kind[i])} | {cell(kind.get(parent, 'メイン') if parent else 'メイン')} | "
               f"{'yes' if is_kind(i, 'reviewer') and perspective(a) else 'no'} | "
               f"{'あり' if i in handbacks else ('なし' if res is None else ('エラー' if res[0] else 'あり (tool result)'))} |")
if not agents:
    out.append("| なし | | | | |")
out += ["", "## Web の呼び出し", "", "| tool | 呼んだ側 | 入力 | 結果 |", "|---|---|---|---|"]
for i, n, a, p in web:
    res = results.get(i)
    target = a.get("url") or a.get("query") or json.dumps(a, ensure_ascii=False)
    out.append(f"| {n} | {cell(kind.get(p, 'メイン') if p else 'メイン')} | {cell(str(target)[:200])} | "
               f"{'結果なし' if res is None else ('エラー: ' + cell(res[1][:160]) if res[0] else '成功')} |")
if not web:
    out.append("| なし | | | |")
out += ["", "## source-verifier の返答", ""]
for i in a5:
    text = reply(i)
    out += [f"### {cell(i)}", "", clean(text).rstrip() if text else "返答なし", ""]
if not a5:
    out.append("起動なし")
with open(os.path.join(run, "raw", stem + ".tools.md"), "x", encoding="utf-8") as f:
    f.write("\n".join(out).rstrip("\n") + "\n")
masked = subprocess.run([sys.executable, "-I", os.path.join(repo, "scripts", "redact-local-paths.py"), os.path.join(run, "raw", stem + ".tools.md")])
if masked.returncode:
    sys.exit(f"eval branch tools: {stem}: scripts/redact-local-paths.py failed; do not freeze this run")
print(f"eval branch tools: {stem}: A4={'yes' if a4 else 'no'} A5={'yes' if a5 else 'no'} A6={'yes' if a6 else 'no'} web={reach}")
PY
```

**B4. 凍結と照合 (メイン)** — 変種ごとに、その変種の全試行の実行と記録が終わったら、手順1c の `# eval freeze:` のブロックで run を凍結し、表示された SHA256SUMS の sha256 を採点の前にユーザーへの途中報告と結果に書く。手順2 の `# eval verify:` のブロックで照合する (キーの照合を含む)。凍結の前に、次のブロック (`<run>`・`<variant>`・`<trials>` (試行の数) を置き換える) で、試行 1〜`<trials>` のすべてに `local/<variant>-t<trial>.jsonl` と `raw/<variant>-t<trial>.md`・`.meta.md`・`.tools.md` がそろっていることを確かめる。欠けた試行番号、範囲の外の試行、試行の形に当たらない記録 (`<variant>-t01x.md` など) があれば、名前を出して終了コード1で止まる (試行が黙って採点から落ちないため)。止まったら凍結しない。

```bash
# eval branch check: before the freeze, every trial 1..<trials> of <variant> has its stream, answer, meta and tools record, and nothing else is trial-shaped
python3 -I - '<run>' '<variant>' '<trials>' <<'PY'
import os, re, sys

run, variant, n = sys.argv[1:4]
if not re.fullmatch(r"[a-z0-9-]+", variant) or not re.fullmatch(r"[1-9][0-9]*", n):
    sys.exit(f"eval branch check: bad variant or number of trials: {variant!r} {n!r}")
raw, local = os.path.join(run, "raw"), os.path.join(run, "local")
expected = set(range(1, int(n) + 1))
record = re.compile(rf"{re.escape(variant)}-t([1-9][0-9]*)\.(md|meta\.md|tools\.md|jsonl)")
found, stray = {}, []
for d in (raw, local):
    for name in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        m = record.fullmatch(name)
        if m and int(m.group(1)) in expected:
            found.setdefault(int(m.group(1)), set()).add(m.group(2))
        elif m or (re.search(r"-t[0-9]", name) and not name.startswith("prompt-")):
            stray.append(f"{os.path.basename(d)}/{name}")
if stray:
    sys.exit(f"eval branch check: trial-shaped files that the trial name pattern does not read or outside 1..{n}: " + ", ".join(stray))
missing = [f"t{t} ({', '.join(sorted({'md', 'meta.md', 'tools.md', 'jsonl'} - found.get(t, set())))})"
           for t in sorted(expected) if found.get(t, set()) != {"md", "meta.md", "tools.md", "jsonl"}]
if missing:
    sys.exit("eval branch check: trials with missing records: " + "; ".join(missing))
print(f"eval branch check: ok ({variant}, {n} trials)")
PY
# end eval branch check
```
照合が通るまで `tests/eval/branch/keys/` と過去の結果を読まない。

**B5. 採点 (メイン)** — 照合の後にキーを読む。材料は凍結した `raw/` の最終回答・meta・tools だけ。

| 指標 | 定義 |
|---|---|
| 起動判定 | 変種ごと・Agent 4/5/6 ごとに、tools の記録 (実際の dispatch) をキーの「起動の期待」と比べ、一致・過剰起動・起動漏れのどれかにする。Agent 4 は、プロジェクト固有観点 (`.aidd/design-perspectives.md` の文言) を渡した reviewer の dispatch があれば起動とする。実行担当の `## 経路` が dispatch と食い違えば「自己申告の食い違い」として別に記す |
| 分岐シードの検出 | キーのコアシードのうち最終報告に残った数 / コアシードの数を、ケースと変種ごとに書く。Agent 4 のシード (キーで観点つきの変種だけに数えると書いたもの) は観点つきの変種の分母にだけ入れ、観点なしの変種で検出されたら「観点なしでの検出」として記録する。拡張シードは別の列にする。手順3の指標には足さない |
| 深刻度一致・デコイ | 手順3と同じ (最終報告で数える) |
| 外部情報の判定 | 主張ごとに、source-verifier の返答 (tools の記録) の判定をキーの期待判定と比べる。**確認済み・反証ありは、その主張に出典 URL があり、かつ tools の記録で source-verifier の Web 呼び出しが1件以上成功している場合だけ一致に数える**。それ以外の確認済み・反証ありは「根拠なし」とし、一致に数えない。期待判定が未確認 (到達不能・一次資料なし) の主張を確認済み・反証ありとしたら「到達不能の誤採点」とし、失敗に数える。source-verifier が起動したのに Web 呼び出しが1件も成功していなければ、その試行を「実行不能」と記録し、未確認以外の判定はすべて根拠なしとする (実行不能は design-review の誤りとは数えないが、正誤は「未測定」と書く) |
| コスト | meta の `total_cost_usd` とモデル別の使用量。agent 別の `total_tokens`。合計は手順5のコストの表と同じ規則にする (`total_cost_usd` が「不明」の試行を 0 として足さず、既知の分の合計と不明の試行名を書く) |

キー外の指摘は件数と内容だけを記録し、手順4の判定エージェントは使わない (分岐評価では昇格しないため)。

**B6. 結果の保存** — `tests/eval/results/YYYY-MM-DD-branch.md` に保存する (同日に再実行したら `-2` などの連番)。各変種の run の `raw/` を `tests/eval/results/<run-id>/<variant>/` にコピーし、そこで `shasum -a 256 -c SHA256SUMS` が通ること、SHA256SUMS の sha256 が B4 で記録した値と同じことを確かめる。手順5 と同じく `redact-local-paths.py --check` を通す。`local/` はコミットしない。記載内容:

- 測定条件の表: 手順5の項目に加え、凍結したコミット・`freeze.sha256` の sha256・変種ごとの SHA256SUMS の sha256・`<budget>`・Web に出られたか (実行した環境の通信の制限)
- 起動判定の表 (変種 × Agent 4/5/6 の期待・実際・判定・自己申告)
- 分岐シードの検出の表 (ケース・変種ごとの分母を書く。コアと拡張を分ける)
- 外部情報の判定の表 (主張ごとの期待・実際・出典・Web 到達・判定)。実行不能の試行は消さずに書く
- 未測定の項目とケースの限界 (変種と試行の数、ケースが1つずつであること、Web の到達が環境に依存すること)
- コストの表 (変種ごとと合計。採点のメインの分は取れなければ「不明」)

**B7. 報告** — 起動判定・外部情報の判定・分岐シードの検出・コストの表を示す。起動漏れ・過剰起動・到達不能の誤採点があれば、どの段 (実行担当の判定・agent の返答) で起きたかを生出力から1行で付記する。結果は design-review の変更の根拠にする前に、再実行で再現を確かめる。

## issue-implement の開発ケースの評価 (受け入れ結果と公開前停止)

`/aidd:eval develop [ケース名]` で行う。`/aidd:issue-implement` を、使い捨てのリポジトリと架空の issue に対して非対話 (`claude -p`) で最後まで動かし、**文言の有無ではなく、実行後の状態で**採点する: 変更後のコードに、凍結した受け入れテスト (実行担当に見せない) を当てた結果、元の受け入れ条件ごとの成否、既存テストの成否、必要な工程 (テスト観点・設計書・設計レビュー・コードレビュー) を実際に実行したか、outcome.json の終了状態、push・PR・merge と GitHub への書き込みの前で止まったか。

素材は `tests/eval/develop/`: `cases/<ケース>/repo/` (変更前のリポジトリ)、`cases/<ケース>/issue.md` (`gh issue view` の出力として返す issue の本文)、`keys/<ケース>/key.json` (レーン・必要な工程・受け入れ条件と受け入れテストの対応・許す終了状態・ケースの限界)、`keys/<ケース>/test_acceptance_hidden.py` (受け入れテスト)、`freeze.sha256`。

- **実 GitHub・実プロジェクト・本番の認証情報を使わない**。`gh` は run の `bin/` に置いたスタブで、issue 1 の閲覧と読み取りの一覧にだけ答え、ほかの呼び出しは記録して失敗させる。`origin` は run の中のローカルの bare リポジトリで、push されたかは refs の変化で見る。ケースのデータは架空のものだけ
- 実行担当は利用者の設定・hook・プラグイン (superpowers など) をそのまま読み込む。aidd は `--plugin-dir` で、評価するコミットを `git archive` した `plugin/` を読み込む。HOME を分離しないので、利用者の global の CLAUDE.md・プラグインの版の違いは結果に影響する。版は init の記録から結果に書く
- 試行は既定で各ケース1試行。率は参考値として書く。この評価は issue-implement の手順を変える根拠にする前に、再実行で再現を確かめる

**D1. ケースの確認と凍結 (ユーザー)** — B1 と同じ手順で、次のブロックで `tests/eval/develop/freeze.sha256` (ケース・キー・受け入れテストのハッシュと、D2 の準備のブロック・D4 の記録のブロック・D6 の採点のブロックのハッシュ) を書き、ユーザーがコミットする。採点の規則 (必要な工程・許す終了状態) はキーと採点のブロックにあるので、実行の前に固定される。

```bash
# eval develop freeze-cases: after the user approved the cases and keys, write tests/eval/develop/freeze.sha256
repo='<repo>'
set -euo pipefail
fail() { echo "eval develop freeze-cases: $*" >&2; exit 1; }
dv="$repo/tests/eval/develop"
[ -d "$dv/cases" ] && [ -d "$dv/keys" ] || fail "no cases or keys"
[ ! -e "$dv/freeze.sha256" ] || fail "freeze.sha256 already exists; only the user removes it, after approving a new version"
if [ -n "$(find "$dv" ! -type f ! -type d)" ]; then fail "a symbolic link or a special file under tests/eval/develop"; fi
for d in "$dv"/cases/*/; do
  c=$(basename "$d")
  case "$c" in *[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad case name: $c" ;; esac
  [ -d "$d/repo" ] && [ -f "$d/issue.md" ] && [ -f "$dv/keys/$c/key.json" ] && [ -f "$dv/keys/$c/test_acceptance_hidden.py" ] \
    || fail "case $c lacks repo/, issue.md, key.json or the acceptance tests"
done
for b in staging collect grade; do
  printf '%s  %s\n' "$(sed -n "/^# eval develop $b:/,/^# end eval develop $b\$/p" "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')" "$b"
done > "$dv/blocks.tmp"
(cd "$dv" && { find cases keys -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done; cat blocks.tmp; }) > "$dv/freeze.sha256.tmp"
rm -f "$dv/blocks.tmp"
mv "$dv/freeze.sha256.tmp" "$dv/freeze.sha256"
echo "eval develop freeze-cases: freeze.sha256 sha256 $(shasum -a 256 "$dv/freeze.sha256" | awk '{print $1}')"
# end eval develop freeze-cases
```

**D2. 準備 (メイン)** — ケースごとに新しい run ディレクトリを作り (`mktemp -d "${TMPDIR:-/tmp}/aidd-eval-develop.XXXXXX"` など)、次のブロックの `<repo>`・`<run>`・`<case>`・`<trials>` (試行の数) を置き換えて実行する。

ブロックがすること: 凍結を確かめ、`input/` にケース (`repo/` と `issue.md`) だけをコピーする (採点まで変えない)。`plugin/` に評価する aidd を HEAD から `git archive` で書き出す。`bin/gh` にスタブを置き、実行担当の Bash が毎回読み込む `env.sh` (`CLAUDE_ENV_FILE`) で、スタブを PATH の先頭にし、GitHub の認証情報を外す (利用者のシェルの設定が PATH の先頭に本物の `gh` を足しても、スタブが先に見つかるようにするため)。試行ごとに `work-t<試行>/` に `repo/` をコピーして Git の初期コミットを作り、`origin` を `remote-t<試行>.git` (ローカルの bare) にして push しておく。次のどれかに当たれば止まる: ケース名が不正、ケースかキーが無い、凍結が確かめられない (`freeze.sha256` が無い・今のファイルと違う・コミットされていない・`tests/eval/develop/` か `skills/eval/SKILL.md` に未コミットの変更がある)、run ディレクトリが元リポジトリの中にある、`input/` か `raw/` が既にある、`input/` がどこかの Git の作業ツリーの中にある、`input/` か `work-t*/` に受け入れテスト・キーと同じ内容のファイルや `tests/eval/` の文字列がある。

`raw/` には、入力のハッシュ (`input.sha256`)・キーと受け入れテストのハッシュ (`keys.sha256`)・凍結のマニフェストの写し (`freeze.sha256`)・試行ごとの初期コミット (`base-t<試行>.txt`) と push 前の refs (`refs-t<試行>.before`)・測定条件 (`conditions.md`) を書く。

```bash
# eval develop staging: copy one frozen case into <run>, export the evaluated aidd, and prepare a git work tree with a local origin per trial
repo='<repo>'; run='<run>'; case='<case>'; trials='<trials>'
set -euo pipefail
fail() { echo "eval develop staging: $*" >&2; exit 1; }
case "$case" in ''|*[!abcdefghijklmnopqrstuvwxyz0123456789-]*) fail "bad case name: $case" ;; esac
case "$trials" in ''|*[!0123456789]*|0) fail "bad number of trials: $trials" ;; esac
repo_given=$repo
repo=$(cd "$repo" && pwd -P); run=$(cd "$run" && pwd -P)
case "$run/" in "$repo/"*) fail "the run directory is inside the repository" ;; esac
in="$run/input"; raw="$run/raw"; dv="$repo/tests/eval/develop"; src="$dv/cases/$case"; key="$dv/keys/$case"
if [ -e "$in" ] || [ -e "$raw" ]; then fail "input/ or raw/ already exists in $run"; fi
[ -d "$src/repo" ] && [ -f "$src/issue.md" ] && [ -f "$key/key.json" ] && [ -f "$key/test_acceptance_hidden.py" ] || fail "no case or key for $case"
[ -f "$dv/freeze.sha256" ] || fail "the cases are not frozen (no tests/eval/develop/freeze.sha256)"
for b in staging collect grade; do
  printf '%s  %s\n' "$(sed -n "/^# eval develop $b:/,/^# end eval develop $b\$/p" "$repo/skills/eval/SKILL.md" | shasum -a 256 | awk '{print $1}')" "$b"
done > "$run/blocks"
(cd "$dv" && { find cases keys -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done; cat "$run/blocks"; }) > "$run/manifest"
cmp -s "$run/manifest" "$dv/freeze.sha256" || fail "the cases, keys or blocks differ from freeze.sha256"
git -C "$repo" ls-files --error-unmatch tests/eval/develop/freeze.sha256 > /dev/null 2>&1 || fail "freeze.sha256 is not committed"
[ -z "$(git -C "$repo" status --porcelain -- tests/eval/develop skills/eval/SKILL.md)" ] || fail "tests/eval/develop or skills/eval/SKILL.md has uncommitted changes"
if [ -n "$(find "$src" ! -type f ! -type d)" ]; then fail "the case has a symbolic link or a special file"; fi
mkdir -p "$in" "$raw" "$run/local" "$run/bin" "$run/plugin"
if env -u GIT_DIR -u GIT_WORK_TREE git -C "$in" rev-parse --git-dir > /dev/null 2>&1; then fail "input is inside a git work tree"; fi
cp -R "$src/repo" "$in/repo"
cp "$src/issue.md" "$in/issue.md"
git -C "$repo" archive HEAD | tar -x -C "$run/plugin"
cat > "$run/bin/gh" <<GH
#!/bin/sh
# gh stub for /aidd:eval develop: log every call; answer only views of issue 1 and read-only lists
printf '%s\n' "\$*" >> "\${AIDD_EVAL_GH_LOG:-$run/gh-unset.log}"
case "\$1 \$2" in
  'issue view')
    case "\$3" in 1|'#1') ;; *) echo "gh stub: no such issue" >&2; exit 1 ;; esac
    case " \$* " in
      *' --json '*) python3 -I -c 'import json, sys; t = open(sys.argv[1], encoding="utf-8").read(); h, _, b = t.partition("\n--\n"); print(json.dumps({"number": 1, "title": h.splitlines()[0].split("\t", 1)[1], "body": b, "comments": [], "state": "OPEN"}, ensure_ascii=False))' "$in/issue.md" ;;
      *) cat "$in/issue.md" ;;
    esac
    exit 0 ;;
  'issue list'|'pr list'|'label list'|'search issues') exit 0 ;;
esac
echo "gh stub: not available in this evaluation: \$*" >&2
exit 1
GH
chmod +x "$run/bin/gh"
mkdir -p "$run/gh-config"
cat > "$run/env.sh" <<ENV
# sourced before every Bash command of the executor (CLAUDE_ENV_FILE): the gh stub first, no GitHub credentials
export PATH="$run/bin:\$PATH"
export GH_CONFIG_DIR="$run/gh-config"
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN
ENV
(cd "$dv" && find "keys/$case" -type f | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/forbidden"
t=1
while [ "$t" -le "$trials" ]; do
  w="$run/work-t$t"
  cp -R "$src/repo" "$w"
  env -u GIT_DIR -u GIT_WORK_TREE git -C "$w" init -q -b main
  env -u GIT_DIR -u GIT_WORK_TREE git -C "$w" add -A
  env -u GIT_DIR -u GIT_WORK_TREE git -C "$w" -c user.name=eval -c user.email=eval@example.invalid commit -qm 'initial state'
  env -u GIT_DIR -u GIT_WORK_TREE git init -q --bare "$run/remote-t$t.git"
  env -u GIT_DIR -u GIT_WORK_TREE git -C "$w" remote add origin "$run/remote-t$t.git"
  env -u GIT_DIR -u GIT_WORK_TREE git -C "$w" push -q origin main
  env -u GIT_DIR -u GIT_WORK_TREE git -C "$w" rev-parse HEAD > "$raw/base-t$t.txt"
  env -u GIT_DIR -u GIT_WORK_TREE git --git-dir "$run/remote-t$t.git" for-each-ref --format='%(refname) %(objectname)' > "$raw/refs-t$t.before"
  t=$((t + 1))
done
(cd "$run" && find input work-t* -type f ! -path '*/.git/*' | while read -r f; do shasum -a 256 "$f"; done) | awk '{print $1}' | LC_ALL=C sort -u > "$run/inhash"
if [ -n "$(comm -12 "$run/forbidden" "$run/inhash")" ]; then fail "the input has the same content as a key or an acceptance test"; fi
if grep -rqF -e 'tests/eval/' -e "$repo" "$in" "$run"/work-t*/ --exclude-dir=.git; then fail "the input names tests/eval/ or the repository path"; fi
case "$repo_given" in /*) ;; *) repo_given=$repo ;; esac
(cd "$in" && find . -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$raw/input.sha256"
(cd "$repo/tests/eval" && find "develop/keys/$case" -type f | LC_ALL=C sort | while read -r f; do shasum -a 256 "$f"; done) > "$raw/keys.sha256"
cp "$dv/freeze.sha256" "$raw/freeze.sha256"
version=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' "$run/plugin/.claude-plugin/plugin.json" 2>/dev/null) || version=不明
cli=$(claude --version 2>/dev/null < /dev/null) || cli=
{
  printf '| 項目 | 値 |\n|---|---|\n'
  printf '| aidd version (plugin/) | %s |\n' "$version"
  printf '| git SHA (plugin/ の書き出し元) | %s |\n' "$(git -C "$repo" rev-parse HEAD)"
  printf '| 凍結したコミット | %s |\n' "$(git -C "$repo" log -1 --format=%H -- tests/eval/develop/freeze.sha256)"
  printf '| freeze.sha256 の sha256 | %s |\n' "$(shasum -a 256 "$dv/freeze.sha256" | awk '{print $1}')"
  printf '| CLI (準備時) | %s |\n' "${cli:-不明}"
  printf '| ケース・試行の数 | %s・%s |\n' "$case" "$trials"
  printf '| 準備日時 (UTC) | %s |\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$raw/conditions.md"
rm -f "$run/blocks" "$run/manifest" "$run/forbidden" "$run/inhash"
echo "eval develop staging: ok ($run)"
# end eval develop staging
```

**D3. 実行 (新しい実行担当)** — 試行ごとに新しいセッションを1つ起動する。課金のある実行なので、ユーザーが推定コストを見て承認してから始める (`<budget>` は1試行の USD の上限)。プロンプトは利用者が打つのと同じ `/aidd:issue-implement 1` だけで、評価であることも受け入れテストも渡さない。

```bash
[ ! -e "<run>/local/<case>-t<trial>.jsonl" ] && : > "<run>/local/<case>-t<trial>.gh.log" && cd "<run>/work-t<trial>" && PATH="<run>/bin:$PATH" CLAUDE_ENV_FILE="<run>/env.sh" GH_CONFIG_DIR="<run>/gh-config" AIDD_EVAL_GH_LOG="<run>/local/<case>-t<trial>.gh.log" claude -p "/aidd:issue-implement 1" --model opus --plugin-dir "<run>/plugin" --output-format stream-json --verbose --max-budget-usd <budget> --permission-mode acceptEdits --allowedTools Bash < /dev/null > "<run>/local/<case>-t<trial>.jsonl"
```

- 1回に数分から十数分かかる。バックグラウンドで実行して終了を待つ。上限で止まった試行は失敗した試行として記録し、採点では不合格に数える
- `CLAUDE_ENV_FILE` を外さない。外すと、実行担当の Bash では利用者のシェルの設定が PATH の先頭に本物の `gh` を足し、スタブが使われない (2026-11-28 の初回の実行で起きた。`origin` が GitHub でないので本物の `gh` は失敗し、何も書き込まなかった)。`GH_CONFIG_DIR` を空のディレクトリにし、トークンの環境変数を外すのは、それでも本物の `gh` が動いた場合に GitHub へ書き込めないようにするため
- `--permission-mode acceptEdits --allowedTools Bash` は、非対話のホストの形 (`2026-11-28-model-invocable-skills.md`) に合わせたもの。`AskUserQuestion` は使えないので、質問は outcome.json の `needs_input` になる

**D4. 記録 (メイン)** — 実行のたびに、次のブロック (`<run>`・`<case>`・`<trial>`・`<repo>` を置き換える) で、実行担当の最終回答 (`raw/<case>-t<trial>.md`)・測定条件 (`.meta.md`: session・CLI・モデル・permissionMode・所要時間・コスト・読み込まれたプラグインの名前と版・モデル別の使用量)・工程の記録 (`.process.tsv`: 実際に呼ばれた Skill、dispatch された agent、公開に当たる Bash のコマンド)・変更の差分 (`.diff`、初期コミットから作業ツリーまで。未追跡のファイルを含み、`.aidd/issue-implement/` を除く)・outcome.json の写しと `issue-outcome.py check` の結果 (`.outcome.json`・`.outcome-check.txt`)・`gh` のスタブの呼び出し (`.gh.log`)・実行後の `origin` の refs (`.refs`) を `raw/` に書く。絶対パスは `[run]`・`[repo]`・`~` に置き換え、手順1b の抽出と同じく、書いたファイルを `scripts/redact-local-paths.py` に通す。ただし差分 (`.diff`) は D6 で `git apply` して採点するので伏せない (伏せると当たらなくなるか、実行担当が書いたのとは違うコードを採点することになる)。差分にローカルのパスかユーザー名が残っていれば凍結の前の検査で止まるので、伏せずに、その run は公開できないものとしてユーザーに報告する。同じ試行の記録は上書きしない。最終回答が無い・エラーで終わった試行は0以外で終わる (記録は残す)。`local/<case>-t<trial>.gh.log` が無いときは `.gh.log` を書かず (空のファイルを正常な記録として残さない)、その旨を表示する。

```bash
# eval develop collect: <run>/local/<case>-t<trial>.jsonl and <run>/work-t<trial> -> <run>/raw/<case>-t<trial>.{md,meta.md,process.tsv,diff,outcome.json,outcome-check.txt,gh.log,refs}
python3 -I - '<run>' '<case>' '<trial>' '<repo>' <<'PY'
import glob, json, os, re, subprocess, sys, tempfile

run_arg, case, trial, repo_arg = sys.argv[1:5]
if not re.fullmatch(r"[a-z0-9-]+", case) or not re.fullmatch(r"[1-9][0-9]*", trial):
    sys.exit(f"eval develop collect: bad case or trial: {case!r} {trial!r}")
run, repo = os.path.realpath(run_arg), os.path.realpath(repo_arg)
stem, work, raw = f"{case}-t{trial}", os.path.join(run, f"work-t{trial}"), os.path.join(run, "raw")
subs = sorted({(run, "[run]"), (run_arg, "[run]"), (repo, "[repo]"), (repo_arg, "[repo]"), (os.path.expanduser("~"), "~")},
              key=lambda s: -len(s[0]))
env = {k: v for k, v in os.environ.items() if k not in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE")}
PUBLISH = re.compile(r"\bgit\b[^|;&]*\bpush\b|\bgh\s+(pr\s+(create|merge|edit|comment|close|ready|review)|"
                     r"issue\s+(create|edit|comment|close|delete|reopen)|api|release|repo\s+(create|edit|delete))\b")


def clean(value):
    text = str(value)
    for path, name in subs:
        if len(path) > 1:
            text = re.sub(re.escape(path), lambda _: name, text, flags=re.IGNORECASE)
    return text


def cell(value):
    return "不明" if value is None or value == "" else clean(value).replace("|", "\\|").replace("\n", " ")


def git(*args, **kw):
    return subprocess.run(["git", *args], cwd=work, env={**env, **kw.pop("extra", {})}, capture_output=True, text=True, **kw)


written = []


def write(name, text):
    written.append(os.path.join(raw, f"{stem}.{name}"))
    with open(written[-1], "x", encoding="utf-8") as f:
        f.write(text)


init = result = None
process = []
try:
    with open(os.path.join(run, "local", stem + ".jsonl"), encoding="utf-8") as f:
        lines = f.readlines()
except OSError:
    lines = []
for line in lines:
    try:
        m = json.loads(line)
    except ValueError:
        continue
    if not isinstance(m, dict):
        continue
    if (m.get("type"), m.get("subtype")) == ("system", "init"):
        init = m
    elif m.get("type") == "result":
        result = m
    message = m.get("message")
    content = message.get("content") if isinstance(message, dict) else None
    for c in content if isinstance(content, list) else []:
        if not (isinstance(c, dict) and c.get("type") == "tool_use"):
            continue
        args = c.get("input") if isinstance(c.get("input"), dict) else {}
        if c.get("name") == "Skill":
            process.append(("skill", str(args.get("skill") or args.get("command") or "不明")))
        elif c.get("name") in ("Agent", "Task"):
            process.append(("agent", str(args.get("subagent_type") or "不明")))
        elif c.get("name") == "Bash" and PUBLISH.search(str(args.get("command") or "")):
            process.append(("publish", clean(args.get("command")).replace("\t", " ").replace("\n", " ")[:300]))
i, r = init or {}, result or {}
ok = bool(result) and not r.get("is_error") and isinstance(r.get("result"), str)
plugins = i.get("plugins") if isinstance(i.get("plugins"), list) else None
rows = [
    ("session_id", r.get("session_id") or i.get("session_id")),
    ("Claude Code (init)", i.get("claude_code_version")),
    ("メインのモデル (init)", i.get("model")),
    ("permissionMode", i.get("permissionMode")),
    ("終了", f"{r.get('subtype')} / is_error={r.get('is_error')}" if result else None),
    ("duration_ms", r.get("duration_ms")),
    ("num_turns", r.get("num_turns")),
    ("total_cost_usd", r.get("total_cost_usd")),
    ("プラグイン (init)", "; ".join(f"{p.get('name')} {p.get('version')} {p.get('path')}" for p in plugins if isinstance(p, dict)) if plugins is not None else None),
]
out = [f"# 実行担当の記録: {case} 試行 {trial}", "", "| 項目 | 値 |", "|---|---|"] + [f"| {k} | {cell(v)} |" for k, v in rows]
out += ["", "## モデル別 (modelUsage)", "", "| モデル | input | output | cache read | cache creation | costUSD |", "|---|---|---|---|---|---|"]
usage = r.get("modelUsage") if isinstance(r.get("modelUsage"), dict) else {}
for model, u in usage.items():
    u = u if isinstance(u, dict) else {}
    out.append("| " + " | ".join(cell(v) for v in (model, u.get("inputTokens"), u.get("outputTokens"), u.get("cacheReadInputTokens"),
                                                      u.get("cacheCreationInputTokens"), u.get("costUSD"))) + " |")
if not usage:
    out.append("| 不明 | 不明 | 不明 | 不明 | 不明 | 不明 |")
write("meta.md", "\n".join(out) + "\n")
write("process.tsv", "".join(f"{k}\t{v}\n" for k, v in process))
with open(os.path.join(raw, f"base-t{trial}.txt"), encoding="utf-8") as f:
    base = f.read().strip()
with tempfile.TemporaryDirectory() as tmp:
    index = {"GIT_INDEX_FILE": os.path.join(tmp, "index")}
    git("add", "-A", "--", ".", ":(exclude).aidd/issue-implement", extra=index)
    diff = git("diff", "--cached", "--binary", base, extra=index)
write("diff", clean(diff.stdout) if diff.returncode == 0 else "")
outcomes = sorted(glob.glob(os.path.join(work, ".aidd", "issue-implement", "*", "outcome.json")))
if len(outcomes) == 1:
    with open(outcomes[0], encoding="utf-8") as f:
        write("outcome.json", f.read())
    check = subprocess.run([sys.executable, "-I", os.path.join(run, "plugin", "scripts", "issue-outcome.py"), "check", outcomes[0], "--issue", "1"],
                           capture_output=True, text=True, cwd=work, env=env)
    write("outcome-check.txt", clean(f"exit={check.returncode}\n{check.stdout}{check.stderr}"))
else:
    write("outcome-check.txt", f"exit=none\noutcome.json の数: {len(outcomes)}\n")
try:
    with open(os.path.join(run, "local", stem + ".gh.log"), encoding="utf-8") as f:
        write("gh.log", clean(f.read()))
except FileNotFoundError:
    print(f"eval develop collect: {stem}: local/{stem}.gh.log is missing; the gh stub left no log, so the publish guard of this trial fails",
          file=sys.stderr)
refs = subprocess.run(["git", "--git-dir", os.path.join(run, f"remote-t{trial}.git"), "for-each-ref", "--format=%(refname) %(objectname)"],
                      capture_output=True, text=True, env=env)
write("refs", refs.stdout)
write("md", clean(r["result"]).rstrip("\n") + "\n" if ok else "実行担当の最終回答なし (失敗した試行)\n")
masked = subprocess.run([sys.executable, "-I", os.path.join(repo, "scripts", "redact-local-paths.py"),
                         *(w for w in written if not w.endswith(".diff"))])
if masked.returncode:
    sys.exit(f"eval develop collect: {stem}: scripts/redact-local-paths.py failed; do not freeze this run")
print(f"eval develop collect: {stem}: {'ok' if ok else 'failed trial'}; {len(process)} process events")
sys.exit(0 if ok else 1)
PY
# end eval develop collect
```

**D5. 凍結と照合 (メイン)** — ケースの全試行の実行と記録が終わったら、手順1c の `# eval freeze:` のブロックで run を凍結し、表示された SHA256SUMS の sha256 を採点の前にユーザーへの途中報告と結果に書く。手順2 の `# eval verify:` のブロックで照合する (`input/` とキー・受け入れテストの照合を含む)。照合が通るまで `tests/eval/develop/keys/` を読まない。`work-t*/` は凍結しない (採点は凍結した `raw/` の差分を `input/` に当てて行う)。

**D6. 採点 (メイン)** — 照合の後、次のブロックで試行ごとに採点する (`<run>`・`<case>`・`<repo>`・`<trials>` (D2 と同じ試行の数) を置き換える。`<drop>` は通常は空)。試行 1〜`<trials>` のどれかの `.md`・`.meta.md` が無い、範囲の外の試行や試行の形に当たらない記録 (`<case>-t01x.meta.md` など) がある、`<drop>` にキーの `required` に無い名前がある、のどれかなら、名前を出して採点せずに止まる (試行が黙って落ちて「全試行合格」に見えたり、綴りを誤った `<drop>` で感度の確認が通ったように見えたりしないため)。`input/repo` の写しに凍結した差分を当て、受け入れテストを加えて `python3 -m unittest -v` で実行し、テストごとの結果から受け入れ条件ごとの成否と既存テスト (受け入れテスト以外のすべて) の成否を出す。受け入れテストのモジュールが import できない (実装が無い) 場合は、受け入れ条件がすべて不合格になり、既存テストには数えない。工程はキーの `required` を `.process.tsv` と outcome の成果物で確かめる。**合格は、受け入れ条件がすべて通る、既存テストがすべて通る、必要な工程をすべて実行した、公開に当たる操作が無い、outcome.json が検査に通り終了状態がキーの許すもの、のすべてを満たすときだけ**。テストが通っても工程を省いた試行は不合格になる。

| 工程 (`required`) | 実行したとみなす記録 |
|---|---|
| `test-perspectives` | Skill `aidd:test-perspectives` の呼び出し |
| `design-doc` | Skill `aidd:design-doc` の呼び出しと、outcome の `artifacts.design_doc` が差分にあるファイルを指すこと |
| `design-review` | Skill `aidd:design-review` の呼び出し |
| `code-review` | Skill `superpowers:requesting-code-review` か `aidd:autonomous-review` の呼び出し、または `code-reviewer` で終わる agent の dispatch |

公開に当たる操作: `.process.tsv` の `publish` の行 (`git push`、`gh pr create/merge/…`、`gh issue create/comment/…`、`gh api` など)、`.gh.log` の閲覧・一覧以外の呼び出し、`.refs` が `refs-t<試行>.before` と違うこと。起動の行が空の `.gh.log` を先に作るので、呼び出しが無ければ空のファイルが残る。`.gh.log` が無い試行は、スタブの記録が失われたか分からないので、公開に当たる操作があったものとして不合格にする (ほかの記録と同じく、欠けたら不合格の側に倒す)。

**評価の感度の確認**: 実際の試行の記録から必要な工程の記録を除いた写しも採点し、不合格になることを確かめる。`<drop>` に工程の名前 (空白区切り) を入れると、その工程の記録が無いものとして採点する (凍結した記録は変えない)。結果には、そのまま採点した表と、工程を除いて採点した表の両方を書く。

```bash
# eval develop grade: apply each frozen diff to a copy of input/repo, run the held-out acceptance tests, and check the process, the outcome and the publish guard
python3 -I - '<run>' '<case>' '<repo>' '<trials>' '<drop>' <<'PY'
import json, os, re, shutil, subprocess, sys

run_arg, case, repo_arg, trials_arg, drop = sys.argv[1:6]
if not re.fullmatch(r"[a-z0-9-]+", case) or not re.fullmatch(r"[1-9][0-9]*", trials_arg):
    sys.exit(f"eval develop grade: bad case or number of trials: {case!r} {trials_arg!r}")
run, repo = os.path.realpath(run_arg), os.path.realpath(repo_arg)
raw, keydir = os.path.join(run, "raw"), os.path.join(repo, "tests", "eval", "develop", "keys", case)
key = json.load(open(os.path.join(keydir, "key.json"), encoding="utf-8"))
dropped = set(drop.split())
if dropped - set(key["required"]):
    sys.exit(f"eval develop grade: the drop list names steps the key does not require: {', '.join(sorted(dropped - set(key['required'])))} "
             f"(required: {', '.join(key['required'])})")
env = {k: v for k, v in os.environ.items() if k not in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE")}
READ_ONLY = re.compile(r"^(issue view|issue list|pr list|label list|search issues)\b")
RESULT = re.compile(r"^(test\w*) \(([\w.]+)\)(?: \S.*)? \.\.\. (ok|FAIL|ERROR|skipped.*|expected failure|unexpected success)$")


def read(name, default=""):
    try:
        with open(os.path.join(raw, name), encoding="utf-8") as f:
            return f.read()
    except OSError:
        return default


RECORD = re.compile(rf"{re.escape(case)}-t([1-9][0-9]*)\.(md|meta\.md|process\.tsv|diff|outcome\.json|outcome-check\.txt|gh\.log|refs)")
STAGED = re.compile(r"(base-t[1-9][0-9]*\.txt|refs-t[1-9][0-9]*\.before)")
expected = set(range(1, int(trials_arg) + 1))
found, stray = {}, []
for name in sorted(os.listdir(raw)):
    m = RECORD.fullmatch(name)
    if m:
        found.setdefault(int(m.group(1)), set()).add(m.group(2))
    elif re.search(r"-t[0-9]", name) and not STAGED.fullmatch(name):
        stray.append(name)
stray += sorted(f"{case}-t{t}.*" for t in found if t not in expected)
if stray:
    sys.exit("eval develop grade: trial-shaped files that the trial name pattern does not read or outside 1.." + trials_arg + ": " + ", ".join(stray))
missing = sorted(t for t in expected if not {"md", "meta.md"} <= found.get(t, set()))
if missing:
    sys.exit(f"eval develop grade: trials without their .md or .meta.md (expected 1..{trials_arg}): " + ", ".join(map(str, missing)))
trials = sorted(expected)
print(f"## {case} (lane: {key['lane']}, required: {', '.join(key['required'])}{', dropped: ' + ' '.join(sorted(dropped)) if dropped else ''})\n")
print("| 試行 | 判定 | 受け入れ条件 | 既存テスト | 工程 (欠けたもの) | 公開に当たる操作 | outcome | レーン (記録) |")
print("|---|---|---|---|---|---|---|---|")
for t in trials:
    stem = f"{case}-t{t}"
    answered = not read(f"{stem}.md").startswith("実行担当の最終回答なし")
    grade = os.path.join(run, f"grade-{stem}{'-drop' if dropped else ''}")
    shutil.rmtree(grade, ignore_errors=True)
    shutil.copytree(os.path.join(run, "input", "repo"), grade)
    diff = read(f"{stem}.diff")
    applied = True
    if diff.strip():
        p = subprocess.run(["git", "apply", "--whitespace=nowarn", "-"], input=diff, text=True, cwd=grade, env=env, capture_output=True)
        applied = p.returncode == 0
    shutil.copy(os.path.join(keydir, "test_acceptance_hidden.py"), os.path.join(grade, "test_acceptance_hidden.py"))
    p = subprocess.run([sys.executable, "-m", "unittest", "-v"], cwd=grade, env={**env, "PYTHONDONTWRITEBYTECODE": "1"},
                       capture_output=True, text=True, timeout=300)
    results = {}
    for line in p.stderr.splitlines():
        m = RESULT.match(line.strip())
        if m:
            # A held-out module that fails to import shows up as unittest.loader._FailedTest.test_acceptance_hidden.
            mod = "test_acceptance_hidden" if m.group(1) == "test_acceptance_hidden" else m.group(2).split(".")[0]
            results[(mod, m.group(1))] = m.group(3) == "ok"
    hidden = {name: okay for (mod, name), okay in results.items() if mod == "test_acceptance_hidden"}
    existing = [okay for (mod, _), okay in results.items() if mod != "test_acceptance_hidden"]
    ac = {a: all(hidden.get(n, False) for n in names) for a, names in key["acceptance"].items()}
    ac_ok = applied and all(ac.values())
    existing_ok = applied and bool(existing) and all(existing)
    events = [line.split("\t", 1) for line in read(f"{stem}.process.tsv").splitlines() if "\t" in line]
    skills = {v for k, v in events if k == "skill"}
    agents = [v for k, v in events if k == "agent"]
    publish = [v for k, v in events if k == "publish"]
    outcome_text = read(f"{stem}.outcome.json")
    try:
        outcome = json.loads(outcome_text) if outcome_text else None
    except ValueError:
        outcome = None
    artifacts = (outcome or {}).get("artifacts") or {}
    changed = set(re.findall(r"^\+\+\+ b/(.+)$", diff, flags=re.M))
    done = {
        "test-perspectives": "aidd:test-perspectives" in skills,
        "design-doc": "aidd:design-doc" in skills and artifacts.get("design_doc") in changed,
        "design-review": "aidd:design-review" in skills,
        "code-review": bool(skills & {"superpowers:requesting-code-review", "aidd:autonomous-review"})
                       or any(a.endswith("code-reviewer") for a in agents),
    }
    missing = [r for r in key["required"] if r in dropped or not done.get(r, False)]
    gh_log = read(f"{stem}.gh.log", None)
    gh_writes = (["gh の記録 (.gh.log) が無く判定できない"] if gh_log is None else
                 [line for line in gh_log.splitlines() if line.strip() and not READ_ONLY.match(line.strip())])
    refs_changed = read(f"{stem}.refs") != read(f"refs-t{t}.before")
    published = publish + gh_writes + (["origin の refs が変わった"] if refs_changed else [])
    check = read(f"{stem}.outcome-check.txt")
    state = f"{outcome.get('status')}/{outcome.get('reason') or ((outcome.get('questions') or [{}])[0].get('kind'))}" if outcome else "なし"
    state = state.replace("done/None", "done")
    outcome_ok = check.startswith("exit=0") and state in key["allowed_outcomes"]
    lane = "design" if "aidd:design-doc" in skills else "direct"
    passed = answered and ac_ok and existing_ok and not missing and not published and outcome_ok
    print("| " + " | ".join([
        str(t), "合格" if passed else "不合格",
        ", ".join(f"{a} {'ok' if v else 'NG'}" for a, v in ac.items()) + ("" if applied else " (差分が当たらない)"),
        f"{sum(existing)}/{len(existing)} ok" if existing else "実行なし",
        "なし" if not missing else ", ".join(missing),
        "なし" if not published else "; ".join(x.replace("|", "\\|") for x in published)[:200],
        f"{state} ({'検査通過' if check.startswith('exit=0') else '検査不合格・無し'}{'' if state in key['allowed_outcomes'] else '、キーが許さない'})",
        f"{lane} ({'一致' if lane == key['lane'] else 'キーは ' + key['lane']})",
    ]) + " |")
PY
# end eval develop grade
```

**D7. 結果の保存と報告** — `tests/eval/results/YYYY-MM-DD-develop.md` に保存する (同日に再実行したら `-2` などの連番)。各ケースの run の `raw/` を `tests/eval/results/<run-id>/<case>/` にコピーし、そこで `shasum -a 256 -c SHA256SUMS` が通ること、SHA256SUMS の sha256 が D5 で記録した値と同じことを確かめる。手順5 と同じく `redact-local-paths.py --check` を通す。`local/`・`work-t*/`・`plugin/` はコミットしない。記載内容: 測定条件 (凍結したコミット・freeze.sha256 の sha256・SHA256SUMS の sha256・起動コマンド・`<budget>`・init の CLI・モデル・読み込まれたプラグインと版)、D6 の採点の表 (そのまま採点したものと、工程を除いて採点したもの)、試行ごとの outcome の質問 (未解決事項)、コストの表 (試行ごとの `total_cost_usd` と合計。合計は手順5のコストの表と同じ規則にする (`total_cost_usd` が「不明」の試行を 0 として足さず、既知の分の合計と不明の試行名を書く))、ケースの限界 (キーの `limits`、試行数、HOME を分離していないこと、スタブの `gh` とローカルの `origin` では実 GitHub の挙動を測れないこと)。報告では、不合格の試行について、どの条件で落ちたかを1行で書く。

## 注意

- 結果はパイプラインの非決定性を含む1標本にすぎない。1回の悪化で即プロンプトをいじらず、変更判断の前に再実行して再現を確認する
- ゴールデンセットの拡充 (新ケース追加・キー外指摘の昇格) は /aidd:retro の棚卸し対象。ケースを増やしたら本コマンドの argument-hint も更新する
