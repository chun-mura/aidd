#!/bin/bash
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
design_review="$repo_root/skills/design-review/SKILL.md"
reviewer="$repo_root/agents/reviewer.md"
refuter="$repo_root/agents/refuter.md"
adr_command="$repo_root/skills/adr/SKILL.md"
issue_implement="$repo_root/skills/issue-implement/SKILL.md"
design_doc="$repo_root/skills/design-doc/SKILL.md"
test_perspectives="$repo_root/skills/test-perspectives/SKILL.md"

grep -F -- '--depth=standard|deep' "$design_review"
grep -F -- '既定は `--depth=standard`' "$design_review"
grep -F -- '`--depth=deep`' "$design_review"
grep -F -- 'high/mid がなければ refuter を起動しない' "$design_review"
grep -F -- 'standard では反証後の high/mid を直接報告する' "$design_review"
grep -F -- '指摘なしの場合は' "$reviewer"
grep -F -- '1行だけ' "$reviewer"
grep -F -- '引用箇所と必要最小限の関連パス' "$refuter"
grep -F -- '--review-delta' "$design_review"
grep -F -- '差分と必要な周辺文脈' "$design_review"
grep -F -- '全体再レビュー' "$design_review"
# Agent 2 covers the data model and the design-level part of performance (#85).
# N+1 is decided in the implementation, so the perspective must exclude it explicitly.
grep -F -- 'スキーマを緩める選択に、理由と検討した代替案' "$design_review"
# design-doc asks for a rationale only for schema-loosening choices, so the review must
# not ask for one on ordinary type choices (#93).
grep -F -- 'それ以外の型の選択には根拠の記載を求めない' "$design_review"
if grep -Fq -- '型の選択と正規化に根拠があるか' "$design_review"; then
  exit 1
fi
grep -F -- 'インデックスの前提' "$design_review"
grep -F -- '件数の上限なく全件を読む経路' "$design_review"
grep -F -- 'N+1 などクエリの実装で決まることは扱わない' "$design_review"
# Agent 2 checks concurrent access only when the design shows it, and design-doc asks for the
# countermeasure in the same section, so the two stay one-to-one (#3).
grep -F -- '競合・二重実行・破損への対策 (排他、冪等、楽観ロック、原子的な書き込みなど) が書かれているか' "$design_review"
grep -F -- '同時アクセスが設計書から読み取れない場合は推測で指摘しない' "$design_review"
grep -F -- '競合・二重実行・破損への対策 (排他、冪等、楽観ロック、原子的な書き込みなど) を書く' "$design_doc"
# Storing sensitive data goes to Agent 6, not Agent 2, because security stays in one agent (#3).
grep -F -- '機微情報 (個人情報・プロンプト・認証情報など) をファイル・ログ・キャッシュに保存する場合' "$design_review"
grep -F -- 'stored in files, logs, or caches that other users or processes may read' "$repo_root/agents/security-reviewer.md"
grep -F -- 'または機微情報をファイル・ログ・キャッシュに保存する場合は、レビュー結果の最後に実装後の `/security-review`' "$design_review"
grep -F -- 'or store sensitive data in files, logs, or caches. Launched' "$repo_root/agents/security-reviewer.md"
# The small-target shortcut skips only the reviewer dispatch: a target that meets the Agent 6
# condition still gets Agent 6, and --security only stands in for that condition (#200).
grep -F -- 'ただし Agent 6 の起動条件に当たる場合は、このショートカットでも Agent 6 だけは dispatch する' "$design_review"
grep -F -- '小規模対象のショートカットでメインが直接レビューする場合も、この条件に当たれば Agent 6 だけは dispatch する' "$design_review"
grep -F -- '`--security` 指定時は判定を省いてこの条件に当たったとみなし、`--no-security` 指定時は起動しない' "$design_review"
grep -F -- '指摘は Agent 1-4 (ショートカットではメインの直接レビュー) と同じく反証ステージ・裁定に合流する' "$design_review"
if grep -Fq -- '判定を省いて必ず起動し' "$design_review"; then
  echo "design-review: --security must only stand in for the Agent 6 condition (#200)" >&2
  exit 1
fi
# Agent 2 asks whether a design that expects an external call to raise on failure handles a
# partial failure returned as a value, only when the call is in the design (#201).
grep -F -- '外部の API・ライブラリの呼び出しが設計書から読み取れ、その失敗を例外で受ける前提に立っている場合は、一部だけの失敗が例外にならず戻り値などで返る可能性を設計が扱っているか' "$design_review"
grep -F -- '外部の API・ライブラリの呼び出しが設計書から読み取れない場合は推測で指摘しない' "$design_review"
# The implementation-side security checks use the same storage condition as Agent 6, so a
# design flagged at design time is not dropped at implementation time (#110).
grep -F -- '公開エンドポイント、権限設定)、または機微情報 (個人情報・プロンプト・認証情報など) をファイル・ログ・キャッシュに保存する。' "$issue_implement"
grep -F -- '外部公開エンドポイント) に触れる場合、または機微情報 (個人情報・プロンプト・認証情報など) をファイル・ログ・キャッシュに保存する場合のみ出力する' "$test_perspectives"
grep -F -- '保存先の権限 (他のユーザー・プロセスから読めないか)' "$test_perspectives"
grep -F -- 'この分類を出力する変更では must を最低1本含める' "$test_perspectives"
# design-review holds its own re-review stop rule (#347).
grep -F -- '0件のラウンドが2回続いたら止める。初回を含めて3ラウンドで満たさなければ反復を止め' "$design_review"
grep -F -- '追跡先 (確定した Issue / ADR の番号、または承認後の `.aidd/review-dismissed.md` への理由つき追記)' "$design_review"
grep -F -- '全ソースの最大番号 +1' "$adr_command"
grep -F -- 'git symbolic-ref --quiet refs/remotes/origin/HEAD' "$adr_command"
grep -F -- 'refs/remotes/origin/' "$adr_command"
grep -F -- '検討した代替案' "$adr_command"
grep -F -- '| 原要件 (出典) | 設計判断 | 観点 (優先度) | テスト (ファイル:テスト名) | 前提を壊して落ちたか | 実行結果 | 未実装の理由と人の判断 |' "$issue_implement"
grep -F -- 'must の観点は全件' "$issue_implement"
# The completion report traces each original requirement to its decision, test and run result,
# or to the reason it was left out and who accepted that, without a new requirements ledger (#124).
grep -F -- '原要件は全件を載せる' "$issue_implement"
grep -F -- 'reqd の要件定義書 (`docs/requirements/`) があれば、そこにある既存の番号・見出し' "$issue_implement"
grep -F -- '1 で推測と分類した要件は、一次情報で裏付けるまで原要件に数えない' "$issue_implement"
grep -F -- '既存テストでカバー済みとした観点も、そのテストのファイルとテスト名と実行結果を書く' "$issue_implement"
grep -F -- '失敗・未実行を pass と書かない' "$issue_implement"
grep -F -- '人の判断がまだ無ければ「未判断」と書く' "$issue_implement"
grep -F -- '「未判断」の行が残るあいだは、2 の手順で人に上げるか、6 の deferred として追跡先を決めるまで完了にしない' "$issue_implement"
grep -F -- '完了報告で止める場合は、未完了であると明記する' "$issue_implement"
grep -F -- '- 設計判断: 設計レーンでは設計書の該当する節、直行レーンでは 2 で自分で決めた点と人に上げて決まった点のうち、その原要件に関わるもの。無ければ「なし」' "$issue_implement"
grep -F -- '番号が無ければ、ファイルパスと見出し (または行) で指す' "$issue_implement"
grep -F -- '「設計判断」と「未実装の理由と人の判断」の列は、上の報告項目' "$issue_implement"
grep -F -- 'E2E・移行・性能・ロールバックの検証は、原要件か変更の性質が求めるものだけを' "$issue_implement"
grep -F -- '実施 (コマンドと結果)・不要と判断した理由・未実施 (理由) のどれかで書く' "$issue_implement"
grep -F -- '原要件に無い非機能目標 (性能の数値など) を自分で設けず、そのための検証も足さない' "$issue_implement"
if grep -F -- '| 観点 (優先度) | テスト (ファイル:テスト名) | 前提を壊して落ちたか | 未実装の理由 |' "$issue_implement"; then
  echo "issue-implement must trace from the original requirement, not from the perspective alone" >&2
  exit 1
fi
# issue-implement checks the diff against the placement that design-doc writes, so both
# sides of that contract must stay.
grep -F -- 'コンポーネントごとにコード上の配置 (ディレクトリ・ファイル) を書く' "$design_doc"
# design-review Agent 1 checks that placement too, so a design doc that omits it does not
# pass review and leave issue-implement without a placement to check against (#95).
grep -F -- 'コンポーネントごとにコード上の配置 (ディレクトリ・ファイル) が書かれているか' "$design_review"
grep -F -- '既存の構造から外れる配置に理由が書かれているか' "$design_review"
# Agent 1 checks the 「検討した案」 section that design-doc writes (paraphrased candidates,
# rejection reasons off the compared axes), only when the section exists, so a design doc
# without it gets no extra check (#247). Only Agent 1 holds it, so no new agent is added.
agent1_block=$(sed -n '/^\*\*Agent 1 — 構造:\*\*$/,/^\*\*Agent 2 — /p' "$design_review")
for phrase in \
  '設計書に「検討した案」という見出しの節 (`aidd:design-doc` が書く節) がある場合だけ、次も見る' \
  'その節が無い設計書ではこの2点を見ない (節が無いことも、決定事項の表の代案の列など見出しの違う箇所も指摘しない)' \
  '同じ案の言い換え' \
  'パラメータ・設定値・名前だけが違い、構成と責務が同じ候補' \
  '比べた軸 (後戻りの費用・複雑さ・既存構造との整合)' \
  '比較の結果と食い違う理由'; do
  printf '%s\n' "$agent1_block" | grep -qF -- "$phrase" \
    || { echo "design-review Agent 1 lacks: $phrase" >&2; exit 1; }
done
if sed '/^\*\*Agent 1 — 構造:\*\*$/,/^\*\*Agent 2 — /d' "$design_review" | grep -qF -- '検討した案'; then
  echo "design-review: the 検討した案 check belongs to Agent 1 only (#247)" >&2
  exit 1
fi
grep -F -- '同じ案の言い換えやパラメータだけの違いは別の候補に数えない' "$design_doc"
grep -F -- '各候補を後戻りの費用・複雑さ・既存構造との整合で比べる' "$design_doc"
grep -F -- '設計書の「構成と責務」に書かれた配置と照らす' "$issue_implement"
grep -F -- '責務の集中は行数ではなく、この責務の割り当てで判定する' "$issue_implement"
grep -F -- 'どのコンポーネントにも割り当てていない責務' "$issue_implement"
grep -F -- '差分の周りの既存の構造を配置とみなし' "$issue_implement"
grep -F -- '**同じ形の箇所に広げる**' "$issue_implement"
grep -F -- '当てなかった箇所を一覧にして 6 (完了条件) の deferred に回す' "$issue_implement"
grep -F -- '**テストや項目を消すとき**' "$issue_implement"
grep -F -- '代わりのテスト (または不要とした理由) を完了報告に書く' "$issue_implement"
grep -F -- '既定のテスト実行から外れたテスト' "$issue_implement"
# issue-implement section 5: the local review is the official /code-review; the PR review and the
# merge decision are left to the official PR review and a person (#345).
grep -F -- '公式の `/code-review` をこのセッションで実行してレビューを受ける' "$issue_implement"
grep -F -- 'マージするかは人が決める' "$issue_implement"
grep -F -- '対象には作業ブランチを渡し' "$issue_implement"
grep -F -- '**横展開のレビュー**: 差分が守りの処理 (認可・所有の確認、入力の検証、ログに出す値の形、例外の扱い) を足す・直す・共通の関数に切り出す' "$issue_implement"
grep -F -- '同じ形の呼び出し元と兄弟の処理 (同じ種類のエンドポイント・ハンドラ・action) に同じ処理が当たっているか' "$issue_implement"
# The design-time security-reviewer must not stand in for /security-review (#121).
grep -F -- '実装の差分ではないので、`/security-review` の実行済みに数えない' "$issue_implement"
grep -F -- 'その除外を完了報告の残存リスクに書く' "$issue_implement"
# test-perspectives carries the failure-path, removal and sibling-authz perspectives that
# issue-implement 4-5 / 4-6 rely on (#92).
grep -F -- '失敗の分岐では、送出される型だけでなく、その後に起きるべきこと (ロックの解放、残りの要素の処理の続行、部分失敗の後の再実行での回復) を観点にする' "$test_perspectives"
grep -F -- 'コメントや docstring が「再実行で回復する」「呼び出し元が再試行する」などと主張していれば、その主張そのものを観点にする' "$test_perspectives"
grep -F -- '項目・挙動を消す・改名する変更では、それを参照する既存テスト (既定の実行から外れた E2E なども含む) と、消すテストが守っていた性質を観点にする' "$test_perspectives"
grep -F -- '同じ形の既存のエンドポイントにも同じ確認があるかを含む' "$test_perspectives"

# User-invoked skills keep disable-model-invocation: true, so the model does not start them on its own.
for name in adr issue-implement issue-split; do
  frontmatter=$(awk '{ sub(/\r$/, "") } NR == 1 && $0 == "---" { inside = 1; next } inside && $0 == "---" { exit } inside { print }' "$repo_root/skills/$name/SKILL.md")
  if [ "$(printf '%s\n' "$frontmatter" | grep -c 'disable-model-invocation')" != 1 ] \
    || ! printf '%s\n' "$frontmatter" | grep -Fxq 'disable-model-invocation: true'; then
    echo "$name is user-invoked and must keep disable-model-invocation: true exactly once" >&2
    exit 1
  fi
done

# Skills the model starts on its own must not carry disable-model-invocation.
# design-doc, design-review and test-perspectives are called from issue-implement, the
# session-start and tool-reminder nudges, and non-interactive hosts, where an `ask` gate acts as a deny (#196).
for name in design-doc design-review test-perspectives; do
  # CR is dropped so that a CRLF file is read as written; an unreadable frontmatter fails rather than passing as empty.
  # (awk strips the CR itself: a pipe into an awk that exits early would end in SIGPIPE under pipefail.)
  frontmatter=$(awk '{ sub(/\r$/, "") } NR == 1 && $0 == "---" { inside = 1; next } inside && $0 == "---" { exit } inside { print }' "$repo_root/skills/$name/SKILL.md")
  if ! printf '%s\n' "$frontmatter" | grep -Eq '^name: '; then
    echo "$name: SKILL.md frontmatter could not be read" >&2
    exit 1
  fi
  if printf '%s\n' "$frontmatter" | grep -Fq 'disable-model-invocation'; then
    echo "$name must be model-invocable (#196)" >&2
    exit 1
  fi
done

# Skills that write text into the consumer repository say, in the same words, not to write local
# absolute paths (#255).
path_rule='**パスの書き方**: 書く文章には、ローカルの絶対パス (`/Users/<名前>/`・`/home/<名前>/`・一時ディレクトリ) を書かない。リポジトリのファイルはリポジトリからの相対パスで書き、リポジトリの外を指すときは `~` や `<USER>` で伏せる (公開リポジトリでユーザー名が公開されるため)。'
for skill in design-doc adr test-perspectives issue-split; do
  grep -Fq -- "$path_rule" "$repo_root/skills/$skill/SKILL.md" \
    || { echo "skills/$skill/SKILL.md lacks the absolute path rule" >&2; exit 1; }
done
