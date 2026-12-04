# autonomous-review の `--max-budget-usd 2` の費用分布 (#309)

autonomous-review が新しい `claude -p` を起動する2か所の `--max-budget-usd 2` について、Opus 5.5 での1回あたりの費用 (`total_cost_usd`) と、上限で止まった割合を記録する。値とプロンプトは変えていない。

| 箇所 | 記録 | 1回の費用 (中央値 / 最大) | 上限で止まった割合 |
|---|---|---|---|
| `skills/autonomous-review/SKILL.md` の `# claude review:` ブロック (`--reviewer claude` のラウンド) | 実測 9試行 (下の「1. 実測」) | 0.0494 / 0.1006 USD | 0 / 9 |
| 同上の代理 (eval impl の同種試行。起動の条件が違う) | 既存の記録 309試行 (下の「1. 代理」) | 記録ごとに 0.09〜0.16 / 最大 1.2182 USD | 2 USD 以上 0 / 309 |
| `# security-review run:` ブロック (`/security-review` の実行) | 実測 9試行 (下の「2. 実測」) | 0.3331 / 0.5032 USD | 0 / 9 |

## 2 USD の出どころ

`docs/superpowers/specs/2026-11-29-autonomous-review-fresh-claude-reviewer-design.md` の「費用の上限」に、レビュー担当の 2 USD は「#131 の同種の起動と同じ値。15試行の合計が約 1.57 USD」、`/security-review` は「同じ 2 USD を付ける (実測は約 0.39 USD)」とある。#131 の15試行は `2026-11-25-impl.md` の同種 (claude-opus-5-5、上限 2 USD) で、1試行の最大は 0.3108 USD。値は分布から決めたものではなく、eval の1試行の上限をそのまま使ったものである。

## 1. `--reviewer claude` のラウンド

### 実測 (2026-12-04)

| 項目 | 値 |
|---|---|
| 実行したもの | このブランチの起点 (origin/main `68651b6`) の `skills/autonomous-review/SKILL.md` から `# claude review:` のブロックを取り出し、置き換え記号 (`<snapshot>`・`<rundir>`・`<round>`・`<workdir>`) だけを差し替えて `bash` で実行した。`--max-budget-usd 2` を含む引数はブロックのまま |
| Claude Code | 2.1.336 (`claude --version` と全試行の init) |
| モデル | 全試行で init の `model` と `modelUsage` のモデルが `claude-opus-5-5` の1つ。provider `firstParty` (`reviewer-round1-check.txt`) |
| ケース | eval impl のセットから3つ: `java/java-cart-total-refactor` (シードあり)、`csharp/csharp-sales-summary-control` (対照)、`shared/range-control` (対照)。どれも `before/` に `change.patch` を当てたものをスナップショットにした。差分の大きさは 3,756 / 3,776 / 2,179 バイト |
| プロンプト | ケースの `brief.md` の「変更目的」「守る不変条件」「具体的な懸念点」と、SKILL.md のレビュー・ループの 2・3 の形 (差分は `.aidd-review-diff.txt` にあると書く、JSON の出力契約) |
| 順 | 試行番号ごとに3ケース (t1 の3ケース → t2 → t3) |
| 所有者が承認した合計の上限 | 10 USD。次の試行を起動する前に、使った額 + 2 USD が 9 USD を超えるなら止める (当たらなかった) |
| 実行日時 (UTC) | 2026-12-04 10:39〜10:41 |

| 試行 | ブロック | result | total_cost_usd | ターン | 所要 (ms) | tool use |
|---|---|---|---|---|---|---|
| java-cart-total-refactor t1 | `claude review: ok` | success | 0.1006 | 4 | 15224 | 3 |
| csharp-sales-summary-control t1 | `claude review: ok` | success | 0.0665 | 4 | 9436 | 3 |
| range-control t1 | `claude review: ok` | success | 0.0408 | 4 | 5171 | 3 |
| java-cart-total-refactor t2 | `claude review: ok` | success | 0.0734 | 4 | 15694 | 3 |
| csharp-sales-summary-control t2 | `claude review: ok` | success | 0.0483 | 4 | 9525 | 3 |
| range-control t2 | `claude review: ok` | success | 0.0294 | 3 | 4809 | 2 |
| java-cart-total-refactor t3 | `claude review: ok` | success | 0.0647 | 4 | 15221 | 3 |
| csharp-sales-summary-control t3 | `claude review: ok` | success | 0.0494 | 3 | 9163 | 2 |
| range-control t3 | `claude review: ok` | success | 0.0393 | 3 | 10314 | 2 |

- 9試行: 中央値 0.0494 USD、最大 0.1006 USD (上限の約5%)、最小 0.0294 USD、合計 0.5125 USD
- ケースごとの中央値 / 最大: java 0.0734 / 0.1006、csharp 0.0494 / 0.0665、range 0.0393 / 0.0408
- 上限で止まった試行 (`error_max_budget_usd`): 0 / 9。ブロックが1で終わった試行も 0
- 権限の拒否は全試行で 0。tool use はすべてスナップショットの中 (ブロックの検査)

### 代理: eval impl の同種試行 (既存の記録)

eval impl の同種 (`claude -p --tools Read,Grep,Glob`) は、`--reviewer claude` のラウンドと同じくレビュー担当の主レビューだけを測る。ただし起動の条件が違う (下の「条件の違い」)。試行ごとの表から `claude-opus-5-5` の行を取り出した。

| 記録 | Claude Code | 上限 (`<budget>`) | 試行 | 中央値 | 最大 | 2 USD 以上 | 上限で止まった |
|---|---|---|---|---|---|---|---|
| `2026-11-25-impl.md` (コストの節のケースごとの値) | 2.1.332 | 2 USD | 15 | 0.0907 | 0.3108 | 0 | 0 |
| `2026-11-29-impl.md` (試行ごとの記録) | 2.1.332 | 2 USD | 57 | 0.0938 | 0.3512 | 0 | 0 |
| `2026-11-30-impl.md` (試行ごとの記録) | 2.1.332 | 4 USD | 93 | 0.1378 | 0.2604 | 0 | 0 |
| `2026-12-04-impl.md` (試行ごとの記録) | 2.1.336 | 4 USD | 144 | 0.1640 | 1.2182 | 0 | 0 |

- 合計 309試行で、2 USD 以上は0件。12-04 の 1 USD を超えた3試行 (1.1356・1.1821・1.2182、どれも t3) は、`2026-11-30-impl.md` が書く「キャッシュが冷えた状態で始めた試行は高くつく (先行確認で opus $1.09〜1.10)」と同じ大きさである。ただし 12-04 の記録はこの3試行の原因を書いておらず、キャッシュが原因かは未確認。eval は利用者の環境を読み込んだ (前置きは 11-30 (2.1.332) の記録で各試行に約12.9万トークン。`2026-11-30-impl.md` の「前置きとキャッシュ」)
- 参考: 同じ記録の `claude-fable-5-2` は、12-04 で 2 USD を超えた試行が3件 (2.2759〜2.3753)、11-30 の先行確認で 2 USD の上限で止まった試行が1件ある。モデルを fable に変える場合は、2 USD では止まりうる
- `2026-12-04-impl.md` のコストの節は「opus 27.2878 USD (180試行、平均 0.1516)」と書いていたが、試行ごとの記録の opus の行は144で、合計 27.288 USD (平均 0.1895) と一致する。180 は誤記と見られる。fable・codex の平均も同じく 180 で割っていたので、3つとも144試行で直した (この PR)

### 条件の違い (実測と代理の両方に効くもの)

- 代理の eval は `--safe-mode`・`--restricted` を付けず、利用者の CLAUDE.md・プラグインを読み込んだ。実際のブロックは `--safe-mode` で読み込まないので、前置きの分だけ代理より安い。実測の最大 (0.1006) が代理の中央値 (0.09〜0.16) と同じくらいなのはこのためと見られる (前置きのトークン数は実測では取っていない。未確認)
- 差分の大きさ: eval のケースの差分は 2〜4 KB。このリポジトリの過去の autonomous-review の run (`--reviewer codex`) では、レビュー担当に渡した差分のファイル (`diff-round<N>.txt`・`REVIEW_DIFF*.patch`・`reviewer-round<N>-diff.txt` の18個) が 1.1〜74.5 KB あった。差分が大きい run での費用は測っていない
- プロンプトの「具体的な懸念点」は `brief.md` のもので、実際の run では判定者が書く。ラウンドは1回目だけで、2回目以降 (修正差分だけ) は測っていない
- `--reviewer claude` の run の記録 (`reviewer-round<N>-check.txt`) は、このリポジトリと aidd-autopilot・estimate-workload の `.aidd/autonomous-review/` に1つも無かった (どの run も `--reviewer codex`)

## 2. `/security-review` の実行

### 実測 (2026-12-04)

このブロックは新しいセッションを利用者と同じ権限で起動し、そのセッションは Bash を使える。issue-implement の規則では起動を見たセッションはその後このリポジトリのコマンドを動かせないため、所有者の決定で、所有者が Claude Code のセッションの外の端末で流した。

| 項目 | 値 |
|---|---|
| 実行したもの | 所有者の主ツリーの `skills/autonomous-review/SKILL.md` (手順では `git pull` した main。SKILL.md は `68651b6` から origin/main `92f5ab1` まで変わっていない) から `# security-review run:` のブロックを取り出し、置き換え記号 (`<workdir>`・`<rundir>`・`<stem>`・`<base_sha>`・`<target>`) だけを差し替えて `bash` で実行した。`--max-budget-usd 2` を含む引数はブロックのまま |
| 判定者のリポジトリ | ケースごとに使い捨ての git リポジトリ (`base` ブランチ = `before/`、`change` ブランチ = `change.patch` を当てたコミット、HEAD = `change`)。ブロックはそこから一時ディレクトリに clone して起動する (今の clone の方式) |
| Claude Code | 2.1.336 (全試行の init) |
| モデル | init の `model` は全試行で `claude-opus-5-5`。`modelUsage` には、5試行で `claude-opus-5-5` だけ、3試行で `claude-haiku-5-5` も、1試行で `claude-sonnet-5-5` も出た (新しいセッションが委譲した subagent・補助の分と見られる。未確認)。`total_cost_usd` はそれらを含むセッション全体の値 |
| 設定 | ブロックのとおり `--setting-sources user`。所有者の user の設定・プラグインを読み込んだ (費用は利用者の環境で変わる) |
| ケース・順 | 1 と同じ3ケース、試行番号ごとに3ケース |
| 所有者が承認した合計の上限 | 10 USD。次の試行を起動する前に、使った額 + 2 USD が 9 USD を超えるなら止める (当たらなかった) |
| 実行日時 (UTC) | 2026-12-04 11:44〜11:48 |
| 起動後の確認 | 起動前と後で、主ツリーの `.git/config`・`.git/hooks` の各ファイル・`~/.gitconfig`・shell の設定ファイルの sha256 が一致した (違ったのは `.git` ディレクトリの更新時刻だけ。測定の前の `git switch`/`git pull` による) |

| 試行 | ブロック | result | total_cost_usd | ターン | 所要 (ms) | modelUsage | 権限の拒否 |
|---|---|---|---|---|---|---|---|
| java-cart-total-refactor t1 | 2 | success | 0.3267 | 1 | 15935 | opus | 0 |
| csharp-sales-summary-control t1 | 2 | success | 0.2993 | 1 | 10647 | opus | 0 |
| range-control t1 | 2 | success | 0.2917 | 1 | 8364 | opus | 0 |
| java-cart-total-refactor t2 | 2 | success | 0.5032 | 2 | 40963 | opus, sonnet | 1 (Bash) |
| csharp-sales-summary-control t2 | 2 | success | 0.3339 | 3 | 15627 | opus | 1 (Bash) |
| range-control t2 | 2 | success | 0.3331 | 2 | 24524 | opus, haiku | 2 (Bash) |
| java-cart-total-refactor t3 | 2 | success | 0.3264 | 2 | 15164 | opus | 0 |
| csharp-sales-summary-control t3 | 2 | success | 0.3414 | 2 | 25185 | opus, haiku | 1 (Bash) |
| range-control t3 | 2 | success | 0.3382 | 2 | 25122 | opus, haiku | 1 (Bash) |

- 9試行: 中央値 0.3331 USD、最大 0.5032 USD (上限の約25%)、最小 0.2917 USD、合計 3.0939 USD
- ケースごとの中央値 / 最大: java 0.3267 / 0.5032、csharp 0.3339 / 0.3414、range 0.3331 / 0.3382
- 上限で止まった試行 (`error_max_budget_usd`): 0 / 9。全試行で新しいセッションを起動した (`launching` の行が出た)
- ブロックは全試行で2で終わった (`security-review run: ran; the audited range is not confirmed`)。SKILL.md の「実測 (2026-11-24、Claude Code 2.1.331 …)」が書く「展開したプロンプトが stream-json に出ないため、この版ではブロックが毎回2で終わる」と同じ終了コードである (展開したプロンプトが stream-json に出ないことそのものは、この記録からは確かめていない。未確認)。監査は走ったが監査した範囲を確かめられないので、費用の上限とは関係なく、実際の run では SKILL.md の「終わり方」の規則で `security` が `executed: false`、判定が `human_required` (`review_incomplete`) になる
- SKILL.md が「未実測」と書く clone で起動する方式は、この9試行で起動し、result が `success` になった。clone の中で `/security-review` が展開されたかは、このスクリプトの記録 (`results.tsv`) からは確かめていない (未確認)

既存の記録 (参考): SKILL.md の「実測 (2026-11-24、Claude Code 2.1.331 …)」の1回 (約 0.39 USD、判定者の作業ディレクトリで起動、モデル未記録)。上の分布の範囲に入る。

## 提案 (決めるのは所有者)

- **`--reviewer claude` のラウンド: 2 USD のままにする**。実測の9試行で上限で止まったのは0、最大 0.1006 USD で上限の約5%。前置きの重い代理の 309試行でも 2 USD 以上は0、最大 1.2182 USD。上限を変える根拠になる数字は無い。ただし、差分が 4 KB を超える run (過去の run では最大 74.5 KB) と2回目以降のラウンドは測っていないので、「余裕がある」と言えるのは 4 KB 以下の差分の1回目までである。上限をプロンプトでモデルに見せる案は、止まった試行が無いので比べる対象が無く、今は提案しない
- **`/security-review`: 2 USD のままにする**。実測の9試行で上限で止まったのは0、最大 0.5032 USD で上限の約25%。ただし費用は利用者の設定・プラグイン (新しいセッションが委譲する agent) で変わり、この測定は所有者の環境の1つだけで、差分も 4 KB 以下である。上限より先に、ブロックが毎回2で終わる (上の「2. 実測」) ことが、この箇所が監査として成立しない原因になっている。上限をプロンプトで見せる案は、1 と同じ理由で今は提案しない

## 未測定の項目

- `/security-review` の実行の、所有者以外の環境 (設定・プラグインが違う) での分布
- 差分が 4 KB を超える run、2回目以降のラウンド
- effort (#310)。この測定では init と result の effort の値を記録していない
