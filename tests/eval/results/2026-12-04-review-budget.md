# autonomous-review の `--max-budget-usd 2` の費用分布 (#309)

autonomous-review が新しい `claude -p` を起動する2か所の `--max-budget-usd 2` について、Opus 5.5 での1回あたりの費用 (`total_cost_usd`) と、上限で止まった割合を記録する。値とプロンプトは変えていない。

| 箇所 | 記録 | 1回の費用 (中央値 / 最大) | 上限で止まった割合 |
|---|---|---|---|
| `skills/autonomous-review/SKILL.md` の `# claude review:` ブロック (`--reviewer claude` のラウンド) | 実測 9試行 (下の「1. 実測」) | 0.0494 / 0.1006 USD | 0 / 9 |
| 同上の代理 (eval impl の同種試行。起動の条件が違う) | 既存の記録 309試行 (下の「1. 代理」) | 記録ごとに 0.09〜0.16 / 最大 1.2182 USD | 2 USD 以上 0 / 309 |
| `# security-review run:` ブロック (`/security-review` の実行) | **未測定**。既存の記録は1回だけ (下の「2」) | 約 0.39 USD (1回、モデル未記録) | 不明 |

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

**未測定**。所有者の決定 (2026-12-04) で、利用者が自分の端末で流す。このブロックは新しいセッションを利用者と同じ権限で起動し、そのセッションは Bash を使える。issue-implement の規則では、起動を見たセッションはその後このリポジトリのコマンドを動かせないため、この測定を行ったセッションでは起動していない。

既存の記録:

- `skills/autonomous-review/SKILL.md` の「実測 (2026-11-24、Claude Code 2.1.331 …)」: 1回、約 0.39 USD、所要約53秒。判定者の作業ディレクトリで起動した (今の clone の方式ではない)。モデルは記録されていない。新しいセッションは user のプラグインを読み込み、そのプラグインの agent に監査を委譲した (費用は user の環境で変わる)
- このリポジトリの `.aidd/autonomous-review/` に、ブロックを実行した記録が2つある。1つは新しいセッションを起動する前に1で終わり (差分が `.claude/CLAUDE.md` を変えたため)、もう1つはこのセッション内で `/security-review` を動かした旧方式の記録で、どちらにも `total_cost_usd` は無い

測る手順 (利用者が自分の端末で実行する。Claude Code のセッションの中では実行しない):

1. 測定のスクリプト `sec-measure.py` を受け取る (コミットしない)。`# security-review run:` のブロックを SKILL.md から取り出し、置き換え記号だけを差し替えて実行する。eval impl のケースごとに使い捨ての git リポジトリ (`base` ブランチ = `before/`、`change` ブランチ = `change.patch` を当てたコミット) を作る
2. `python3 -I sec-measure.py skills/autonomous-review/SKILL.md tests/eval/impl/sets <出力先> 3 java/java-cart-total-refactor csharp/csharp-sales-summary-control shared/range-control`。合計の上限は 10 USD (使った額 + 2 USD が 9 USD を超えるなら止める)
3. `<出力先>/results.tsv` だけを渡す (試行ごとのブロックの終了コード、result の `subtype`・`total_cost_usd`、init の `model`・`modelUsage`・CLI の版)。生の出力 `security-review-final.txt` は差分を含むので渡さない
4. 終わったら、`.git` の設定と hooks、作業ツリーを確かめる (SKILL.md の「利用者への注意」と同じ)

## 提案 (決めるのは所有者)

- **`--reviewer claude` のラウンド: 2 USD のままにする**。実測の9試行で上限で止まったのは0、最大 0.1006 USD で上限の約5%。前置きの重い代理の 309試行でも 2 USD 以上は0、最大 1.2182 USD。上限を変える根拠になる数字は無い。ただし、差分が 4 KB を超える run (過去の run では最大 74.5 KB) と2回目以降のラウンドは測っていないので、「余裕がある」と言えるのは 4 KB 以下の差分の1回目までである。上限をプロンプトでモデルに見せる案は、止まった試行が無いので比べる対象が無く、今は提案しない
- **`/security-review`: 決められない**。上の「測る手順」の結果を待つ。既存の1回 (約 0.39 USD) は上限の約2割だが、モデル・方式 (clone)・プラグインの構成が今と違う

## 未測定の項目

- `/security-review` の実行の分布 (上の「2」)
- 差分が 4 KB を超える run、2回目以降のラウンド
- effort (#310)。この測定では init と result の effort の値を記録していない
