# superpowers 類似プラグインの比較と、aidd への部分導入の判定 (issue #390)

- 日付: 2026-12-13
- 状態: 調査 (提案。導入の判断は持ち主)
- 範囲 (持ち主の判断, 2026-12-13): 成果物はこの文書だけ。導入先は aidd プラグイン。コード・`plugin.json`・README・CHANGELOG は変えない。導入する場合は別の issue で行う

## いつ読むか

superpowers の代わりや補いになるプラグインを aidd に取り込む (依存に足す・README で案内する・発想を借りる) か考えるとき。各ツールの機能一覧が要るときは、出典の公式リポジトリを読む。この文書は 2026-12-13 時点の判定である。

## 判定の基準

aidd の既存の決定に照らす。新しい基準は作らない。

1. **重複禁止** (README「運用ルール」4、`docs/tips/superpowers-usage.md`): superpowers・Claude Code の組み込み機能・aidd の既存資産と被るものは取り込まない
2. **保守の手間を減らす** (`2026-12-13-slim-design-review-design.md`「意図と理由」の「aidd の保守の手間を減らす。公式ツール・外部ツールで代わりが利き、守りを弱めずに外せるものは外す」): この調査では、取り込むときにも同じ向きで判定する。aidd が外部ツールの中身に依存すると、その改名・構成変更に追随する保守が生まれる
3. **hook は deny だけ** (`.claude/CLAUDE.md`「Architecture」節の Hooks の項目): aidd の hook はコンテキストを注入しない。毎ターン注入する hook や Stop で終了を止める hook を持つツールは、aidd と同時に入れると挙動が読みにくくなる (同時に入れたときの実際の挙動は未確認)
4. **会社のサービス利用の決まり**: 外部の AI CLI (Codex・Gemini など) にコードやプロンプトを送る機能は、会社が承認したサービス・アカウント以外に送れば事前承認が要る。該当する機能は「リスク」の列に書く

「部分導入」の形は次の3つに分けて判定する。

- **依存**: `plugin.json` の `dependencies` に足す。利用者全員に入る
- **案内**: README や `docs/guides/` で「この用途にはこのプラグインを使う」と指す。入れるかは利用者が決める
- **発想の借用**: aidd の既存 skill の文言に考え方を取り込む。重複禁止に当たらない範囲だけ

## 確かめ方

- 2026-12-13 に GitHub の公開ページを読んだ。ライセンス・アーカイブの有無・最終 push 日・star 数は GitHub API (`gh api repos/<owner>/<repo>`) で確かめた
- 機能の一覧と件数は、README などを WebFetch で読んだ結果である。WebFetch は要約を返すので、件数・名称には誤差がありうる。判定を左右する次の事実は、README・LICENSE の原文で確かめた: ECC の改名 (`affaan-m/everything-claude-code` が `affaan-m/ECC` に転送される)、Context Mode が ELv2、BMAD が MIT、gstack の `./setup` が確認なしで `~/.claude/settings.json` に hook を2つ足すこと、Superlite が実行中に止める superpowers の ID (`superpowers@claude-plugins-official`) と aidd の依存 (`superpowers-marketplace`) の違い、Matt Pocock skills が `claude-plugins-official` から入ること
- issue が示す記事のうち、geekbye (https://geekbye.com/blog/best-superpowers-alternatives) には gstack・Superlite・SimFlow が載っていない。zenn (https://zenn.dev/jodycraft/articles/d9e397f531ba03) にはリポジトリの URL が無く、ponytail のリポジトリは検索で特定した

## 結論

- **依存に足すものは無い**。issue の12項目 (Spec Kit / BMAD / OpenSpec を3つに分け、2回出る GSD を1つにすると、下の表の14ツール) のうち、ほとんどは計画から実装・レビューまでの工程全体を持ち、superpowers か aidd の design-doc → issue-split → issue-implement のどちらかと被る。依存に足すと、同じ役目の skill が二重に読み込まれる
- **案内の候補は2つ**。どちらも aidd が持たない働きを埋める
  1. Addy Osmani の agent-skills の accessibility・Web 性能・observability の skill と agent: aidd も性能・運用 (監視・メトリクス設計) を design-review の観点に持ち (`skills/design-review/SKILL.md`)、issue-implement は利用側の a11y テストを実行する。ただし、どれも設計書の観点か利用側のテストの実行であり、監査や計装を進める手順は持たない。agent-skills の accessibility-engineering は axe-core・pa11y を使った WCAG 2.2 AA の監査と修正、observability-and-instrumentation は実装時の計装を扱う (同リポジトリの README)
  2. Context Mode: 大きなツール出力を退避してコンテキストを節約する。superpowers・aidd のどちらとも被らない。ただし ELv2 (OSI のオープンソースではない) である。また PreToolUse で WebFetch を止めて自前の `ctx_*` ツールへ誘導する (README)。aidd の source-verifier は `ctx_*` を持たない (`agents/source-verifier.md` の tools) ので、公式ページを読めず未確認に落ちうる (サブエージェントの呼び出しにも hook が効くかは未確認)。案内するなら、この2点を書く
- **発想の借用の候補は1つ**: ponytail の梯子のうち、標準ライブラリ・プラットフォームの機能・導入済みの依存で済まないかを確かめる段。issue-implement の 4-7 (書き足す前に既存を探す) が探すのは「同じ働きのものがリポジトリにあるか」だけで、この段に当たる文言は無い。梯子の残りの段 (そもそも要るか、リポジトリにあるか) は 4-7・4-8 にすでにある。BMAD の Fast Lane / Full Depth は issue-implement のレーン判定に当たるので借りない
- aidd に近いものが他にもある働きと、無いもの (README の範囲の判定。各ツールの全 skill の本文までは読んでいない):
  - 近いものがある: 公式の資料で確かめて出典を付ける (agent-skills の source-driven-development。ただし対象は実装時の判断で、設計書のレビューではない)、判断を反証にかける (agent-skills の doubt-driven-development)、破壊的な git 操作を止める hook (gstack のガードは既定ブランチへの force push を deny、他は ask。ECC の GateGuard)
  - 確認できなかった: BVA/ECP の導出表つきのテスト観点、関連 ADR の想起 (Matt Pocock skills・agent-skills は ADR を書く・書き換える skill を持つが、想起はしない)

## ツールごとの判定

| ツール | 公式 | ライセンス / 最終 push | 何か | 被る相手 | 判定 | 主なリスク |
|---|---|---|---|---|---|---|
| Everything Claude Code (ECC) | github.com/affaan-m/ECC | MIT / 2026-12-10 | agents・skills・旧 commands が数百、hooks、AgentShield (セキュリティ走査) の全部入り | superpowers (計画・TDD・レビュー)、組み込み (/security-review・auto memory)、aidd の hook (git 系の拒否) | 見送り | 規模とトークン。手動導入では `~/.claude/` の settings・rules・skills に書く。有償の GitHub App が別にある |
| GSD (GSD Core) | github.com/open-gsd/gsd-core (旧 gsd-build/get-shit-done は 2026 年にアーカイブ済み) | MIT / 2026-12-13 | Discuss → Plan → Execute → Verify → Ship を phase 単位で回す。状態を独自のファイルで持ち越す | superpowers の工程全体、aidd の design-doc・issue-split・issue-implement | 見送り | 旧リポジトリとの取り違え。外部のレビュアーにプロンプトを送る hook 点 (`review:pre`) は、使えば会社の承認が要る |
| Context Mode | github.com/mksglu/context-mode | ELv2 / 2026-12-13 | MCP ツール9つと hooks で大きな出力を SQLite に退避し、検索で取り出す | なし (補い合う) | 案内の候補 | OSI のオープンソースではない。組み込みツールの横取りで source-verifier の WebFetch と干渉しうる (未確認)。更新が非常に速い |
| oh-my-claudecode | github.com/Yeachan-Heo/oh-my-claudecode | MIT / 2026-12-13 | team・autopilot・ralph (Stop hook で完了まで続ける) などのマルチエージェント編成 | superpowers (並列・計画・デバッグ)、組み込み (/loop・/code-review)、aidd の hook (破壊的 git の拒否) | 見送り | Stop・PreToolUse hook の干渉。外部 CLI を worker にする機能は会社の承認が要る |
| gstack | github.com/garrytan/gstack | MIT / 2026-12-13 | 既定10個の skill (`/office-hours`・`/review`・`/qa`・`/gstack-ship` など) と破壊的コマンドのガード | superpowers (計画・レビュー)、組み込み (/code-review・/verify)、aidd の hook | 見送り | `./setup` が確認なしで `~/.claude/settings.json` に hook を2つ足す。うち破壊的コマンドのガードは aidd の hook と二重に効く (もう1つは Stop の後片付け)。`/gstack-ship` は aidd が意図して行わない PR 作成まで行う |
| Superlite | github.com/iha2/superlite | MIT / 2026-12-09 | 仕様を渡して自律で実装まで進める。superpowers の構成を土台にしている | superpowers、aidd の issue-implement | 見送り (被る範囲が広いため) | 実行中は `superpowers@claude-plugins-official` を `.claude/settings.local.json` で止める (README)。aidd が依存にしているのは `superpowers-marketplace` の superpowers なので、その版は止まらない。ただし公式マーケットプレイス版を入れている利用者では止まる。並べると両方の起動時の注入が入る |
| SimFlow | 未確認 | 未確認 | 公式の実体を特定できなかった。名前が近い aimsise/simple-workflow (Apache-2.0) は star 1 で、同じものとは確かめられない | 未確認 | 判定しない | 起票者にリポジトリを確かめる必要がある |
| Addy Osmani の agent-skills | github.com/addyosmani/agent-skills | MIT / 2026-12-03 | skills 26、commands 10、agents 5。DEFINE → PLAN → BUILD → VERIFY → REVIEW → SHIP | superpowers (spec・plan・TDD・debugging・review)、aidd (spec-driven ≒ design-doc、documentation-and-adrs ≒ adr) | 一部を案内の候補 (accessibility・Web 性能・observability) | 全体を入れると superpowers と被る skill も入る。skill 単位で有効にできるかは未確認。`/review`・`/plan` などのコマンド名が他と衝突しうる |
| Matt Pocock's skills | github.com/mattpocock/skills | MIT / 2026-12-13 | skills 27 (`to-spec`・`to-tickets`・`implement`・`handoff`・`wayfinder` など)。hooks なし | superpowers (tdd・diagnosing-bugs・grill-me)、aidd (to-spec ≒ design-doc、to-tickets ≒ issue-split、implement ≒ issue-implement) | 見送り | 主な流れが aidd と同じ領域で、二重管理になる。`wayfinder` (大きな作業を課題管理の決定チケットに分けて1つずつ解く) も issue-split に近い領域である。`handoff` (会話を引き継ぎ文書にまとめる) は被らないが、aidd の担当 (設計・レビュー・運用の強制) の外である |
| ponytail | github.com/DietrichGebert/ponytail | MIT / 2026-12-13 | 実装の前に「本当に要るか」を順に問う常時オンの skill と、`/ponytail-review` など | aidd の issue-implement 4-7・4-8、組み込みの /code-review | 見送り (梯子の一部は発想の借用の候補) | SessionStart・UserPromptSubmit・SubagentStart の hook を持つ。SessionStart は superpowers も持つので問題にならないが、毎回のプロンプトとサブエージェントの起動ごとに動く分のコンテキストと挙動への影響は未確認 |
| Compound Engineering | github.com/EveryInc/compound-engineering-plugin | MIT / 2026-12-13 | skills 39。ce-brainstorm → ce-plan → ce-work → ce-compound (学びを `docs/solutions/` に残す) | superpowers のほぼ全体、組み込み (/code-review・/simplify)、aidd (ce-doc-review ≒ design-review、ce-compound ≒ adr の一部) | 見送り | superpowers の代わりの枠組みで、並べると同じ役目が二重になる |
| GitHub Spec Kit | github.com/github/spec-kit | MIT / 2026-12-11 | CLI (`specify`) が `/speckit-*` コマンドとテンプレートを対象リポジトリに生成する。constitution → specify → plan → tasks → implement | superpowers (brainstorming・writing-plans)、aidd の design-doc・issue-split | 見送り | 仕様を repo 内の独自形式で持つため、aidd の設計書・GitHub issue と二重管理になる |
| BMAD Method | github.com/bmad-code-org/BMAD-METHOD | MIT (商標は別の定め) / 2026-12-13 | ペルソナのエージェントで、明確化 → 計画・設計 → 分割 → 構築・検証 | superpowers の工程全体、aidd の design-doc・issue-split・issue-implement | 見送り | 一体の枠組みで、部分だけは取れない。導入で多くのファイルを書く |
| OpenSpec | github.com/Fission-AI/OpenSpec | MIT / 2026-12-12 | CLI が skills を生成する。Explore → Propose → Apply → Archive で、変更の差分 spec を現在の仕様に畳み込む | superpowers (brainstorming・writing-plans)、aidd の design-doc・issue-split | 見送り | テレメトリがある (無効にする設定あり)。design-doc と二重管理になる |

superpowers 自身 (github.com/obra/superpowers) は MIT、最終 push は 2026-12-12 で、依存のままでよい。

## 残る未確認

- SimFlow の実体 (起票者に確かめる)
- Addy Osmani の agent-skills で、skill 単位で有効・無効を切り替えられるか。案内を書く前に確かめる
- Context Mode・gstack・oh-my-claudecode を aidd と同時に入れたときの hook の実際の挙動
- 各ツールの件数 (skills・agents) の正確な値 (WebFetch の要約による。判定は件数に依存しない)

## 次にやること (持ち主の判断)

- 案内の候補2つを README か `docs/guides/` に足すかを決める。足すなら別の issue にし、運用ルール3 (README・CHANGELOG・version) に従う
- 発想の借用の候補 (issue-implement 4-7 に「標準ライブラリ・プラットフォームの機能・導入済みの依存で済まないか」を足す) を採るかを決める。採るなら別の issue にする。skill の変更なので、運用ルール3と契約テストの対象になる
- 見送りとした項目は、状況が変わらない限り再検討しない。変わったと判断する目安は、superpowers を依存から外す、aidd の担当範囲を広げる、のどちらかである
