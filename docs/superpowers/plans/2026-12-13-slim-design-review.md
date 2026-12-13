# design-review を縮める 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** design-review を「メインが観点の一覧で直接レビュー + source-verifier + refuter」に縮め、`reviewer`・`security-reviewer`・`design-arbiter` を削除する。

**Architecture:** Markdown の skill / agent 定義と、それを grep で固定する bash の契約テストだけを変える。アプリの実行時コードは無い。テストを先に新しい文言へ書き換えて落ちるのを見てから、本文を直す。

**Tech Stack:** Markdown、bash の契約テスト、`claude plugin validate`

**Spec:** `docs/superpowers/specs/2026-12-13-slim-design-review-design.md`

## Global Constraints

- hook (`hooks/`)・`tests/hook-contract-test.sh`・`tests/consumer-path-leak-test.sh`・`docs/guides/` は変更しない
- `agents/refuter.md` は消さない (本文の変更もしない)
- 外部の記述の検証を、検索結果の要約だけで済ませる書き方にしない
- 消す agent の名前を挙げている箇所は、規則の意味を変えずに書き直す
- 契約テストは短い核の語句で固定する (文全体を固定しない)。消した規則は「あれば落ちる」検査で固定する
- version は `0.149.0` (origin/main は 0.148.0)。CHANGELOG の項目は1〜2行
- コミットするファイルにローカルの絶対パスを書かない (`bash templates/check-local-paths.sh` で確かめる)
- コミットメッセージは英語、末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`

## Review Focus

1. `--no-security` を付けたのに、設計がセキュリティの条件に当たる → 最後に `/security-review` の推奨が出る (Task 1 のテストで `Agent 6 の条件に当たる場合は` の後継の語句を固定)
2. 外部の記述が1つも無い設計書 → source-verifier を起動しない (Task 1 のテストで「記述が無ければ起動しない」語句を固定)
3. source-verifier が「未確認」を返した外部の記述 → その指摘は取り下げずに残る (取り下げるのは「原文を引用して正しい」と判定した場合だけ。Task 1 で固定)
4. 古い呼び方 `/aidd:design-review x.md --verify-sources` や `--depth=deep` → 黙って無視せず、無くなったフラグとして読み捨てたことを報告する (Task 1 で固定)
5. pr-review-toolkit が未導入の利用者 → issue-implement の silent-failure の代わりのレビューが、消えた `aidd:reviewer` を呼ばずに動く (Task 2 の「消した agent の名前が配布物に残っていない」検査で担保)

---

### Task 0: 作業ブランチ

- [ ] **Step 1:** `git fetch origin` のあと `git switch -c feat/slim-design-review origin/main` (main の作業ツリーにある未追跡の spec と plan はそのまま持ち込まれる)。`git fetch` はサンドボックスの外で実行する
- [ ] **Step 2:** spec と plan をコミットする

```bash
git add docs/superpowers/specs/2026-12-13-slim-design-review-design.md docs/superpowers/plans/2026-12-13-slim-design-review.md
git commit -m "docs: add spec and plan for slimming design-review"
```

### Task 1: design-review の本文と source-verifier

**Files:**
- Modify: `skills/design-review/SKILL.md` (全面的に書き直す)
- Modify: `agents/source-verifier.md` (description と冒頭の「opt-in」の文だけ)
- Test: `tests/command-contract-test.sh` (28〜70 行目の design-review の節)

**Interfaces:**
- Produces: design-review の観点の見出しは `**構造:**`・`**データとエラー:**`・`**実用性:**`・`**セキュリティ (条件付き):**` の4つ。番号付きの観点 1〜6 (責務分割・インターフェース・データフロー・エラー処理・YAGNI・運用) は今の番号のまま残す (design-doc の「6観点と1対1対応」が依存する)。Task 2 はこの見出しを参照する
- Produces: フラグは `--review-delta=<範囲>`・`--security`・`--no-security` の3つ

- [ ] **Step 1: テストを新しい形に書き換える**

`tests/command-contract-test.sh` の design-review の節を次のとおりにする。

- 残す `has`: `'high/mid がなければ refuter を起動しない'`、`--review-delta` の3語句、止めどきの3語句、Agent 2 の観点の語句 (36〜41 行目) 一式、配置と競合の語句 (44〜47 行目)、`'ファイル・ログ・キャッシュに保存'`、`'条件に当たったとみなし'`、`'実装後の `/security-review`'`
- 消す `has`: `'--depth=standard|deep'`、`'既定は `--depth=standard`'`、`'standard では反証後の high/mid を直接報告する'`、`agents/reviewer.md` と `agents/security-reviewer.md` の行、`'Agent 6 だけは dispatch する'`、`'ショートカットではメインの直接レビュー'`、`'Agent 6 の条件に当たる場合は'`
- 足す `has "$design_review"`: `'メインが対象を全文読み'`、`'外部のサービス・API・ライブラリについての記述'`、`'記述が無ければ source-verifier を起動しない'`、`'source-verifier の判定に従う'`、`'原文を引用して'`、`'未確認の記述を誤りとする指摘は取り下げない'`、`'refuter にも source-verifier の結果を渡す'`、STRIDE の6語 `'Spoofing'` `'Tampering'` `'Repudiation'` `'Information Disclosure'` `'Denial of Service'` `'Elevation of Privilege'`、`'具体的な攻撃経路'`、`'セキュリティの条件に当たる場合は'` (Review Focus 1)、`'無くなったフラグ'` (Review Focus 4)、`'読了:'` (読了の報告形式。消す reviewer から移す)
- 足す `lacks "$design_review"`: `'--depth'`、`'--verify-sources'`、`'arbiter'`、`'aidd:reviewer'`、`'aidd:security-reviewer'`、`'並列 dispatch'`
- `has "$repo_root/agents/source-verifier.md"`: `'外部の記述がある設計書では既定で起動'`。`lacks`: `'Opt-in'`、`'You are opt-in'`
- 「検討した案」の検査 (61〜70 行目) は、sed の範囲を `'/^\*\*構造:\*\*$/,/^\*\*データとエラー:\*\*/'` に変える。語句と「範囲の外にあれば落ちる」検査はそのまま
- `has "$design_review" '--depth...'` などを消したあとで、ファイル先頭のコメント `# design-review: flags, refuter/arbiter gating` を `# design-review: flags, refuter gating, source-verifier precedence` に直す

- [ ] **Step 2: テストが落ちるのを見る**

Run: `bash tests/command-contract-test.sh`
Expected: FAIL。`skills/design-review/SKILL.md lacks: メインが対象を全文読み` が出る

- [ ] **Step 3: `skills/design-review/SKILL.md` を書き直す**

frontmatter の `description` は今の文から「Starts several reviewer agents」を「Reviews in the main loop and starts source-verifier and refuter when needed」に替える。`argument-hint` は `"[設計ファイルのパス or 設計の要約] [--review-delta=<前回レビュー後の変更範囲>] [--security | --no-security]"`。本文の順:

1. フラグ: 上の3つを解釈して対象から除く。`--depth`・`--verify-sources` が付いていたら、無くなったフラグとして読み捨て、報告の冒頭にその旨を1行書く
2. `--review-delta` と「再レビューの止めどき」と棄却済みの指摘 (`.aidd/review-dismissed.md`): 今の文をそのまま移す (agent へ渡す、を「レビューに使う」に読み替えるだけ)
3. 対象が独立してマージ可能な単位を2つ以上含むときの `/aidd:issue-split` の提案: 今の文をそのまま移す
4. 読み方: メインが対象を全文読み、読んだファイルを `読了: <files>` で報告の冒頭に書く。未読のファイルについて指摘しない。「無い・設計されていない」と書く前に、後ろの節 (決定事項・改訂履歴・付録) に解決が無いか確かめる。severity: high = リリース時の実害 (データ消失・セキュリティ・本番障害)、mid = 影響範囲が限られるか回避策がある正しさ・保守性の問題、low = 実害のない改善案。指摘には具体的な代案を付ける
5. 観点: `**構造:**` (観点1・2と「検討した案」の2点。今の Agent 1 の文をそのまま)、`**データとエラー:**` (観点3・4。今の Agent 2 の文をそのまま)、`**実用性:**` (観点5・6)、`.aidd/design-perspectives.md` があればその観点を足す (セキュリティ観点は含めない)、`**セキュリティ (条件付き):**` (今の Agent 6 の起動条件の文と、security-reviewer の Process 1〜4・出力形式の要点: 信頼境界を越えるデータフローごとに STRIDE の6分類を順に確かめる、具体的な攻撃経路 (入口 → 手順 → 影響) を書けない懸念は low まで、該当なしなら1行)
6. 外部の記述: 外部のサービス・API・ライブラリについての記述があれば `aidd:source-verifier` を起動する。記述が無ければ source-verifier を起動しない。返ってきた判定 (確認済み / 反証あり / 未確認) を報告に表で載せる
7. 外部の記述の食い違い: 外部の事実に基づく指摘は source-verifier の判定に従う。source-verifier が原文を引用して設計書の記述を正しいとした場合、その記述を誤りとする指摘は取り下げ、理由と引用を報告に残す。未確認の記述を誤りとする指摘は取り下げない
8. 反証: high/mid があるときだけ `aidd:refuter` を起動し、指摘・引用箇所・必要最小限の関連パスと、refuter にも source-verifier の結果を渡す。high/mid がなければ refuter を起動しない。反証が成立した指摘は理由付きで別枠に載せる。low は refuter を通さない
9. 報告: 反証後の high/mid、low、取り下げたもの、外部の記述の表
10. セキュリティの委譲: 今の「## セキュリティ委譲」の文を、Agent 6 をセキュリティ観点に読み替えて移す。`--no-security` で省いたが設計がセキュリティの条件に当たる場合は、実装後の `/security-review` を推奨する

今の本文より短くすること (今 62 行)。

- [ ] **Step 4: `agents/source-verifier.md` を直す**

`description` の `Opt-in via design-review's --verify-sources flag.` を `design-review starts it by default when the design document makes claims about external services, APIs or libraries.` に替える。本文の `You are opt-in and cost more than other reviewers because you search the web — stay focused on the claims worth verifying.` を `You run whenever a design document makes claims about external services, APIs or libraries (外部の記述がある設計書では既定で起動). Searching the web costs more, so stay focused on the claims worth verifying, and read the source page itself rather than relying on search-result summaries.` に替える。

- [ ] **Step 5: テストが通るのを見る**

Run: `bash tests/command-contract-test.sh`
Expected: exit 0。出力に `lacks` も `must not hold` も無い

- [ ] **Step 6: コミット**

```bash
git add skills/design-review/SKILL.md agents/source-verifier.md tests/command-contract-test.sh
git commit -m "feat(design-review): review in the main loop with source-verifier and refuter"
```

### Task 2: 3つの agent を削除し、参照を付け替える

**Files:**
- Delete: `agents/reviewer.md`・`agents/security-reviewer.md`・`agents/design-arbiter.md`
- Modify: `skills/issue-implement/SKILL.md` (59・63・64・65 行目)
- Modify: `templates/design-perspectives.md.template` (5〜6 行目のコメント)、`templates/README.md` (13 行目)
- Modify: `README.md` (10・87・95〜99・129・151 行目)、`.claude/CLAUDE.md` (38・52・115・120〜146 行目)
- Test: `tests/redundancy-contract-test.sh`

**Interfaces:**
- Consumes: Task 1 の観点の見出し名 (`**セキュリティ (条件付き):**`)

- [ ] **Step 1: テストを足す・直す**

`tests/redundancy-contract-test.sh` で:

- 7 行目 `grep -F 'Agent 4 にはセキュリティ観点を含めない'` を `grep -F 'セキュリティ観点は含めない' "$repo_root/skills/design-review/SKILL.md"` に替える
- 8 行目 `grep -F 'Agent 6' …template` を `grep -F 'セキュリティ (条件付き)' "$repo_root/templates/design-perspectives.md.template"` に替える
- 末尾に足す: 3ファイルが無いこと (`[ ! -e "$repo_root/agents/reviewer.md" ]` など3行)。配布物 (`skills/`・`agents/`・`templates/`・`README.md`) に `aidd:reviewer`・`security-reviewer`・`design-arbiter`・`Agent 4`・`Agent 6` が無いこと:

```bash
if grep -rEn 'aidd:reviewer|security-reviewer|design-arbiter|Agent [46]' \
  "$repo_root/skills" "$repo_root/agents" "$repo_root/templates" "$repo_root/README.md"; then
  exit 1
fi
```

- [ ] **Step 2: 落ちるのを見る**

Run: `bash tests/redundancy-contract-test.sh`
Expected: FAIL (agent のファイルがまだある)

- [ ] **Step 3: 削除と書き換え**

- `git rm agents/reviewer.md agents/security-reviewer.md agents/design-arbiter.md`
- issue-implement 59 行目: `(`aidd:reviewer` などの agent を直接 dispatch しただけでは、このレビューに数えない)` → `(サブエージェントを直接 dispatch しただけでは、このレビューに数えない)`
- 63 行目: `aidd:reviewer に` → `general-purpose のサブエージェントに`。65 行目も同じ置き換え (`の観点だけを割り当てる` は残す)
- 64 行目: `設計レーンで design-review の security-reviewer が見たのは設計書であり` → `設計レーンで design-review のセキュリティ観点が見たのは設計書であり` (`実行済みに数えない` は残す)
- design-perspectives の雛形: `Agent 4 が` → `design-review が`、`Agent 6 (STRIDE) が担当する` → `design-review の「セキュリティ (条件付き)」(STRIDE) が担当する`。templates/README.md 13 行目も同じ言い換え
- README: 10 行目と 151 行目の `aidd:reviewer` の文を「aidd は PR 全体のレビューを持たない」「未導入なら general-purpose のサブエージェントで代える」に替える。Agents の表から3行を消し、source-verifier の行の説明を「外部の記述がある設計書で design-review が既定で起動」にする。refuter の行の「design-review から起動」はそのまま。129 行目の `Agent 4` を `design-review` に。Skills の表の design-review の行から「深さ・」と「外部情報源検証」のフラグの言及を外す
- `.claude/CLAUDE.md`: Commands の説明 (38・52 行目) から `agents/reviewer.md` を外す。115 行目の `Agent 6 / security-reviewer` を `design-review's conditional security perspective` に。「The design-review pipeline」の節 (120〜146 行目) を新しい形 (フラグ3つ、メインが直接レビュー、外部の記述で source-verifier、食い違いは verifier に従う、high/mid だけ refuter) の5項目程度に書き直す

- [ ] **Step 4: 通るのを見る**

Run: `bash tests/redundancy-contract-test.sh && bash tests/command-contract-test.sh`
Expected: 両方 exit 0

- [ ] **Step 5: コミット**

```bash
git add tests/redundancy-contract-test.sh skills/issue-implement/SKILL.md templates/design-perspectives.md.template templates/README.md README.md .claude/CLAUDE.md
git commit -m "refactor: drop reviewer, security-reviewer and design-arbiter agents"
```

(`git rm` 済みの3ファイルはステージ済み)

### Task 3: version・CHANGELOG・全体の検証

**Files:**
- Modify: `.claude-plugin/plugin.json` (`"version": "0.149.0"`)、`CHANGELOG.md` (先頭に `## 0.149.0 (2026-12-13)`)
- Modify (リポジトリの外、コミットしない): ワークスペースの `CLAUDE.md` の aidd の行。design-review の説明に agent の並列を書いていれば直す (無ければ触らない)

- [ ] **Step 1:** version を上げ、CHANGELOG に2項目を書く: (1) design-review をメインの直接レビュー + 外部の記述で source-verifier を既定で起動 + 食い違いは source-verifier に従う形にし、`--depth`・`--verify-sources` を外した。reviewer・security-reviewer・design-arbiter を削除した (Refs 設計書のパス)。(2) 利用側の移行: `--depth`・`--verify-sources` を付けた呼び方は読み捨てられる
- [ ] **Step 2: CI と同じ検査を全部回す** (HOME・TMPDIR・CLAUDE_CONFIG_DIR を分け、CLAUDE_PROJECT_DIR を外し、git の global 設定を無視する。`.claude/CLAUDE.md` の手順どおり)

```bash
bash templates/check-local-paths.sh
shellcheck hooks/scripts/*.sh templates/*.sh
claude plugin validate . --strict
for t in command-contract-test.sh consumer-path-leak-test.sh hook-contract-test.sh redundancy-contract-test.sh; do bash "tests/$t" || echo "FAIL $t"; done
```

Expected: どれも exit 0、`FAIL` の行が無い

- [ ] **Step 3: コミット**

```bash
git add .claude-plugin/plugin.json CHANGELOG.md
git commit -m "chore: release 0.149.0"
```

### Task 4: 完了の確かめ (費用がかかる。動かす前に持ち主の承認を取る)

**Files:** リポジトリには何も足さない。`.superpowers/eval-2026-12-13/` (git に入らない) を使う

- [ ] **Step 1:** `.superpowers/eval-2026-12-13/run.sh` に、新しい形を動かす arm `N` を足す: `AIDD` をこのブランチの作業ツリーにし、プロンプトは `/aidd:design-review design.md` (フラグ無し)。出力先は scratchpad の `runs/N-<n>/`
- [ ] **Step 2:** 持ち主に「N を3回、サンドボックスの外で動かす (1回 $1 前後の見込み)」の承認を取る
- [ ] **Step 3:** 3回動かし、各回の最終の assistant テキストを `final.md` に書き出す (`summ.py` と同じ方法)。agent が `aidd:source-verifier` と `aidd:refuter` だけであることを実行記録で確かめる
- [ ] **Step 4:** `key/key.md` の S1〜S3・E1・E2 で採点する (E3 は答えの誤りなので使わない)。合格: 3回とも5項目を検出し、Lambda の上限 (30 分) を誤りとする high / mid が最終報告に残っていない
- [ ] **Step 5:** 不合格なら止めて、結果と原因の見立てを持ち主に報告する (直し方は持ち主と決める)

### Task 5: PR と issue

- [ ] **Step 1:** push して PR を作る (持ち主の承認を取ってから)。本文: 何をしたか1行、なぜ (計測の要約3行と設計書へのリンク)、どう確かめたか (Task 3 の検査と Task 4 の結果)
- [ ] **Step 2:** CI が通ることを確かめる
- [ ] **Step 3:** #371〜#383 を close する。各 issue に「2026-12-13 の方針決定で close (設計書のパス)」の1行を書く。#372 には「ガイドで 24.04 に固定済み。必要になったら起票し直す」を足す
