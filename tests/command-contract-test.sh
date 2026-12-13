#!/bin/bash
# Each rule is pinned by a short core phrase, so rewording around it does not fail CI;
# removed or replaced rules are pinned by "fails if present" checks.
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
design_review="$repo_root/skills/design-review/SKILL.md"
issue_implement="$repo_root/skills/issue-implement/SKILL.md"
design_doc="$repo_root/skills/design-doc/SKILL.md"
test_perspectives="$repo_root/skills/test-perspectives/SKILL.md"

# has FILE PHRASE...: every PHRASE occurs in FILE. lacks FILE PHRASE...: none does.
has() {
  local file=$1 phrase
  shift
  for phrase in "$@"; do
    grep -Fq -- "$phrase" "$file" || { echo "${file#"$repo_root"/} lacks: $phrase" >&2; exit 1; }
  done
}
lacks() {
  local file=$1 phrase
  shift
  for phrase in "$@"; do
    if grep -Fq -- "$phrase" "$file"; then echo "${file#"$repo_root"/} must not hold: $phrase" >&2; exit 1; fi
  done
}

# design-review: flags, refuter gating, source-verifier precedence, re-review and its stop rule (#347).
has "$design_review" 'high/mid がなければ refuter を起動しない' \
  '--review-delta' '差分と必要な周辺文脈' '全体再レビュー' \
  '0件のラウンドが2回続いたら止める' '初回を含めて3ラウンド' '追跡先 (確定した Issue / ADR の番号' \
  'メインが対象を全文読み' '読了:' '無くなったフラグ' \
  '外部のサービス・API・ライブラリについての記述' '記述が無ければ source-verifier を起動しない' \
  'source-verifier の判定に従う' '原文を引用して' '未確認の記述を誤りとする指摘は取り下げない' \
  'refuter にも source-verifier の結果を渡す' '反証あり の記述は' '止めどきの判定に数える'
lacks "$design_review" '--depth' '--verify-sources' 'arbiter' 'aidd:reviewer' 'aidd:security-reviewer' '並列 dispatch'
has "$repo_root/agents/refuter.md" '引用箇所と必要最小限の関連パス'
has "$repo_root/agents/source-verifier.md" '外部の記述がある設計書では既定で起動'
lacks "$repo_root/agents/source-verifier.md" 'Opt-in' 'You are opt-in'

# データとエラー: a rationale only for schema-loosening choices (#93); index and unbounded reads, not
# N+1 (#85); concurrency and partial failures only when the design shows them (#3, #201).
has "$design_review" 'スキーマを緩める選択' 'それ以外の型の選択には根拠の記載を求めない' \
  'インデックスの前提' '件数の上限なく全件を読む経路' 'クエリの実装で決まることは扱わない' \
  '同時アクセスが設計書から読み取れない場合' '一部だけの失敗' '呼び出しが設計書から読み取れない場合'
lacks "$design_review" '型の選択と正規化に根拠があるか'

# design-doc writes what design-review checks: placement (#95) and concurrency countermeasures (#3).
for file in "$design_doc" "$design_review"; do
  has "$file" 'コンポーネントごとにコード上の配置' '競合・二重実行・破損への対策'
done
has "$design_review" '既存の構造から外れる配置'

# Security perspective: stored sensitive data is a security condition, in the skills that act on it
# (#3, #110). STRIDE is walked per boundary-crossing flow; --security only stands in for the
# condition, and a --no-security run that meets it still points at /security-review (#200).
for file in "$design_review" "$issue_implement" "$test_perspectives"; do
  has "$file" 'ファイル・ログ・キャッシュに保存'
done
has "$design_review" 'Spoofing' 'Tampering' 'Repudiation' 'Information Disclosure' 'Denial of Service' \
  'Elevation of Privilege' '具体的な攻撃経路' '条件に当たったとみなし' '実装後の `/security-review`' \
  'セキュリティの条件に当たる場合は' '実装の詳細は求めない'
lacks "$design_review" '判定を省いて必ず起動し'

# The 構造 perspective alone checks the 「検討した案」 section design-doc writes, only when it exists (#247).
agent1_block=$(sed -n '/^\*\*構造:\*\*$/,/^\*\*データとエラー:\*\*/p' "$design_review")
for phrase in '「検討した案」という見出しの節' 'その節が無い設計書ではこの2点を見ない' '同じ案の言い換え' \
  'パラメータ・設定値・名前だけが違い' '比べた軸 (後戻りの費用' '比較の結果と食い違う理由'; do
  printf '%s\n' "$agent1_block" | grep -qF -- "$phrase" \
    || { echo "design-review 構造 lacks: $phrase" >&2; exit 1; }
done
if sed '/^\*\*構造:\*\*$/,/^\*\*データとエラー:\*\*/d' "$design_review" | grep -qF -- '検討した案'; then
  echo "design-review: the 検討した案 check belongs to the 構造 perspective only (#247)" >&2
  exit 1
fi
has "$design_doc" '別の候補に数えない' '後戻りの費用・複雑さ・既存構造との整合'

has "$repo_root/skills/adr/SKILL.md" '全ソースの最大番号 +1' 'git symbolic-ref --quiet refs/remotes/origin/HEAD' '検討した代替案'

# adr: write only when all three conditions hold; overturned ADRs are deleted, their numbers never reused (#292).
has "$repo_root/skills/adr/SKILL.md" '覆しにくい' '文脈がないと意外に見える' '実際に案を比べて選んだ' 'ADR を書かず' \
  '旧 ADR のファイルを消す' '書かない場合も旧 ADR の削除' '--diff-filter=D' '番号は再利用しない'
has "$repo_root/skills/adr-recall/SKILL.md" '旧 ADR を消す' '更新か削除を提案する'
for f in skills/adr/SKILL.md skills/adr-recall/SKILL.md; do
  lacks "$repo_root/$f" 'superseded に更新' '**ステータス**'
done

# Written text is cut by what to write, not by a length cap (#385).
has "$repo_root/templates/CLAUDE.md.template" '1行目で何をしたか' '「なぜ」と' '「どう確かめたか」' '決まった型の節' '繰り返しの要約'
has "$repo_root/skills/issue-split/SKILL.md" '各項目は1〜3行' 'リンクで済ませる' '行数に合わせて削らない'
has "$repo_root/skills/adr/SKILL.md" '**ボリュームは規模で判断**' '4項目を合わせて1-3行'
for f in templates/CLAUDE.md.template skills/issue-split/SKILL.md skills/adr/SKILL.md; do
  lacks "$repo_root/$f" '文字以内'
done

# issue-implement: the completion report traces each original requirement (#124).
has "$issue_implement" '| 原要件 (出典) |' '| 前提を壊して落ちたか |' '| 実行結果 |' '| 未実装の理由と人の判断 |' 'must の観点は全件' '原要件は全件を載せる' \
  'issue 本文・受領した原文・仕様書の該当箇所' 'ファイルパスと見出し (または行) で指す' '裏付けるまで原要件に数えない' \
  'カバー済みとした観点も' '失敗・未実行を pass と書かない' '人の判断がまだ無ければ「未判断」と書く' \
  '「未判断」の行が残るあいだは' '未完了であると明記する' '設計書の該当する節' '2 で自分で決めた点と人に上げて決まった点' '参照する書き方でよい' \
  '原要件か変更の性質が求めるものだけ' '原要件に性能の条件があれば性能' '原要件に無い非機能目標'
lacks "$issue_implement" '| 観点 (優先度) | テスト (ファイル:テスト名) | 前提を壊して落ちたか | 未実装の理由 |'

# issue-implement: ambiguity checks and severity moved in from the retired requirements plugin (#363);
# high is the third class, and the requirements-document source is gone.
has "$issue_implement" '`references/ambiguity-severity.md`' 'high は3つ目として扱う'
has "$repo_root/skills/issue-implement/references/ambiguity-severity.md" '選び方で実装が分岐する' '検証・テストができない' \
  '3分類の3つ目' '合格の値を自分で決めない' '「未実装の理由と人の判断」に'
lacks "$issue_implement" '要件定義書'

# issue-implement: placement against the design, widening a fix, removing tests (#92), the official
# /code-review with the merge left to a person (#345), and design-time review not standing in
# for /security-review (#121).
has "$issue_implement" '「構成と責務」に書かれた配置' '責務の集中は行数ではなく' 'どのコンポーネントにも割り当てていない責務' \
  '差分の周りの既存の構造を配置とみなし' '**同じ形の箇所に広げる**' '当てなかった箇所を一覧にして' \
  '**テストや項目を消すとき**' '代わりのテスト (または不要とした理由)' '既定のテスト実行から外れたテスト' \
  '公式の `/code-review`' 'マージするかは人が決める' '対象には作業ブランチを渡し' \
  '**横展開のレビュー**' '同じ形の呼び出し元と兄弟の処理' 'の観点だけを割り当てる' '実行済みに数えない' 'その除外を完了報告の残存リスクに書く'

# issue-implement: reuse existing code before adding new code, keep out changes nothing asked for,
# and remove scratch files before completion (#297).
has "$issue_implement" '**書き足す前に既存を探す**' '**依頼の外の変更を入れない**' '同じ働きのもの' '使わなかった理由' \
  'どれにもたどれない変更' '一時ファイル・スクリプト'

# test-perspectives carries the perspectives issue-implement 4-5 / 4-6 rely on (#92).
has "$test_perspectives" 'その後に起きるべきこと' 'その主張そのものを観点にする' '消すテストが守っていた性質' \
  '同じ形の既存のエンドポイント' '保存先の権限' 'must を最低1本含める'

# test-perspectives: method choice and derivation-table rules moved in from the retired test-design
# plugin (#364), written only for must perspectives flagged BVA/ECP; issue-implement runs a mutation
# tool only when the consumer has one and points at trailofbits' skill for the analysis.
has "$test_perspectives" '`references/derivation-table.md`' '## 導出表' '印の無い must と' 'カバー済みとして除外した観点には書かない'
has "$repo_root/skills/test-perspectives/references/derivation-table.md" '代表値 / 期待結果' '複数の無効クラスを1行に混ぜない' \
  '仕様の分解能を off-point' 'ありえない行は理由を書いて除く' '例外か無視かを決めて' '無効な遷移を省かない' '印の無い観点'
has "$issue_implement" '観点の出力に導出表があれば' '**mutation testing**' '生き残った mutant' '`mutation-testing` skill' 'ツールを足さない' '実行していないことを1行'
for file in "$issue_implement" "$test_perspectives"; do
  lacks "$file" ':test-design' 'mutation-check'
done

# UI checks moved in from the retired UI plugin (#365): issue-implement drives the changed screen and
# runs the consumer's own VRT / a11y / Storybook tests; test-perspectives grades UI perspectives
# against WCAG 2.2 values, only for UI changes.
has "$issue_implement" 'UI のコンポーネントを足す・変える差分では' 'スクリーンショットで確かめる' 'VRT・a11y・Storybook のテスト' \
  'テストを足さない' '基準の画像の更新' '`/verify`' 'Claude in Chrome' 'Playwright MCP'
has "$test_perspectives" '**UI (条件付き)**' 'UI のコンポーネント (表示・操作・スタイル)' 'WCAG 2.2' '4.5:1' 'は 3:1 以上' '24×24 CSS px' '320 CSS px' \
  '(1.4.1)' '(2.4.7)' '(3.3.1 / 3.3.2)'
lacks "$issue_implement" '見た目の確認 (VRT) は'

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
# design-doc, design-review and test-perspectives are called from issue-implement and from
# non-interactive hosts, where an `ask` gate acts as a deny (#196).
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

# Skills that write text into the consumer repository say not to write local absolute paths (#255).
for skill in design-doc adr test-perspectives issue-split; do
  has "$repo_root/skills/$skill/SKILL.md" '**パスの書き方**' 'ローカルの絶対パス'
done
