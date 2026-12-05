# aidd — AI-Driven Development Knowledge Base

AI駆使のための実行可能資産 + 知見。Claude Code プラグインとして導入可能な、タスク特化の skill・エージェント・hook・テンプレート・方法論の集約。

## 概要

aidd は設計・レビュー・ADR・運用強制 (hook) を担う。実装フェーズ (brainstorming・TDD・デバッグ・計画立案) は持たず superpowers に委ねる ([棲み分け原則](docs/tips/superpowers-usage.md))。`/aidd:issue-implement` も、着手・レーン・レビュー追加・完了の判断の間で superpowers の skill を順に呼ぶ入口である。

- **superpowers (必須)**: `plugin.json` の `dependencies` で宣言しており、`/plugin install aidd@aidd` 時に自動導入・有効化される (Claude Code v2.1.110+)。古いバージョンでは session-start hook が未導入を検知して警告する (ブロックはしない。検知はベストエフォート)
- **pr-review-toolkit (推奨)**: aidd:reviewer は成果物単体の検収用で、PR全体の多観点レビュー (スタイル・テストカバレッジ・サイレント障害・型設計など) は pr-review-toolkit の担当。無くても aidd は動くが、PRレビューの網羅性が下がる

関連ツールとの棲み分け (aidd は重複資産を作らない):

| 領域 | 担当 | aidd との関係 |
|---|---|---|
| UI・デザインシステム (Storybook 中心) | [uidd](https://github.com/chun-mura/uidd) | aidd は汎用タスクのみ |
| テスト設計手法 (BVA/ECP/デシジョンテーブル/PBT/mutation) | [stdd](https://github.com/chun-mura/stdd) | aidd は観点洗い出しと手法適用フラグのみ |
| 要件の形式化・曖昧さ検査 | [reqd](https://github.com/chun-mura/reqd) | `/reqd:new` の出力パスを `/aidd:design-doc` に渡す。発散・対話ヒアリングは superpowers (brainstorming) |
| 工数見積もり (WBS + 3点見積もり + モンテカルロで P50/P80) | [estimate](https://github.com/chun-mura/estimate-workload) | aidd は見積もりしない。要件や設計書のパスを `/estimate:new` に渡す |

## 目次

- [導入 (他プロジェクトから使う)](#導入-他プロジェクトから使う)
- [最初の使い方](#最初の使い方)
- [インデックス](#インデックス) (全資産の正本)
- [詳細ガイド](#詳細ガイド)
- [依存プラグインの互換方針](#依存プラグインの互換方針)
- [運用ルール](#運用ルール)
- [設計ドキュメント](#設計ドキュメント)

## 導入 (他プロジェクトから使う)

### 前提環境

- OS: macOS / Linux (`tool-reminder.sh` が `fcntl` を使うため Windows 非対応)
- 必須コマンド: `bash`, `python3`, `git`。`gh` は PR/issue 関連の hooks・skills が対象とする操作で使用
- 利用側のディレクトリ規約 (`docs/design/`・`docs/adr/`・`.aidd/` など) は [利用側プロジェクトの設定](docs/guides/project-setup.md#ディレクトリ規約)

### 個人で使う

```bash
/plugin marketplace add chun-mura/aidd
/plugin install aidd@aidd
# 実装フェーズを担う superpowers は dependencies 宣言により自動導入される

# 推奨: PR全体レビューを担う pr-review-toolkit も導入
/plugin marketplace add anthropics/claude-plugins-official
/plugin install pr-review-toolkit@claude-plugins-official
```

### チームで使う (プロジェクト単位で自動導入)

利用プロジェクトの `.claude/settings.json` に `templates/team-settings.json.template` の内容をマージしてコミットすると、プロジェクトフォルダを trust したメンバーに aidd のインストールが自動で提案される。更新の配信は `plugin.json` の `version` に固定される (version を上げない限り届かない)。リリース時は必ず version を上げて CHANGELOG に記録する (運用ルール3)。メンバー側は `/plugin update aidd` で追従する。

### ローカルで権限を絞って使う (Claude Code)

**`/aidd:issue-implement` などを自動で動かす前に、権限設定を確認する。** エージェントは利用者の権限で Bash と `gh` を実行する。手順・制約・未検証事項は [ローカルで権限を絞って使う](docs/guides/local-permissions.md) にまとめた:

1. sandbox を有効にする (`templates/sandbox-settings.json.template` をマージ)
2. `gh` には対象リポジトリだけの fine-grained PAT を `GH_TOKEN` で渡す (`gh` を `excludedCommands` に入れない)
3. 対象リポジトリの既定ブランチに ruleset をかける (hook と雛形はミスを防ぐ層にとどまる)
4. Issue のラベルから GitHub Actions で動かすなら [利用側プロジェクトの設定](docs/guides/project-setup.md#issue-のラベルから実装を動かす-任意) の手順と制約を読む (コンテナの隔離と egress の制御は無い)

#### 破壊的な操作をどこで止めるか

GitHub の ruleset・aidd の hook・雛形の `permissions.ask` の分担と、それぞれが止められない書き方は [local-permissions.md の同名の節](docs/guides/local-permissions.md#破壊的な操作をどこで止めるか) に移した。

## 前提環境と利用側プロジェクトの規約

実行環境は [前提環境](#前提環境) に、利用側のディレクトリ規約は [利用側プロジェクトの設定](docs/guides/project-setup.md) に移した。

## 最初の使い方

- 設計書をレビューする: `/aidd:design-review docs/design/<設計書>.md` ([design-review](skills/design-review/SKILL.md))
- 変更のテスト観点を洗い出してから実装する: `/aidd:test-perspectives <実装対象のパスか変更の説明>` ([test-perspectives](skills/test-perspectives/SKILL.md))
- issue 1本を着手判断から完了報告まで進める: `/aidd:issue-implement <issue 番号>` ([issue-implement](skills/issue-implement/SKILL.md)。自動で動かす前に [権限設定](docs/guides/local-permissions.md) を確認する)


## インデックス

### Skills (利用者が呼ぶ。モデルからは自動起動しない)

フラグ・条件分岐・処理の詳細は各 SKILL.md にある。`test-perspectives`・`design-doc`・`design-review` は、モデルが許可なしで起動できる。`issue-implement` と hook の案内がこの3つを使うよう指示しており、非対話のホストでも動かす必要があるため (#196)。

| Skill | 用途 | 呼び方 |
|---|---|---|
| [`design-review/`](skills/design-review/SKILL.md) | 設計や実装方針を多観点レビューする (深さ・差分再レビュー・外部情報源検証・STRIDE のフラグあり)。設計書に「検討した案」の節があれば、候補が同じ案の言い換えでないか・採らなかった理由が比べた軸と合うかも見る | `/aidd:design-review` |
| [`issue-split/`](skills/issue-split/SKILL.md) | 設計を独立マージ可能なPR単位に分割し、承認後に GitHub issue 化する | `/aidd:issue-split` |
| [`adr/`](skills/adr/SKILL.md) | アーキテクチャ決定記録を `docs/adr/NNNN-<slug>.md` に作成する (1 ADR = 1 決定) | `/aidd:adr` |
| [`design-doc/`](skills/design-doc/SKILL.md) | 要件から design-review の6観点に対応した設計書を生成し `docs/design/` に保存する。採否の判断が残る変更では、構造の違う候補を比べた「検討した案」も書く | `/aidd:design-doc` |
| [`issue-implement/`](skills/issue-implement/SKILL.md) | issue 1本を着手ゲートから完了報告まで進める入口 (実装の中身は superpowers と既存資産に委ね、push・PR作成はしない。テスト観点・コードレビュー・必要な監査が終わっていなければ完了にしない。画面・エントリポイントを足す・変える差分は起動確認の扱いを書く) | `/aidd:issue-implement` |
| [`test-perspectives/`](skills/test-perspectives/SKILL.md) | 実装対象・変更差分からテスト観点を洗い出し、BVA/ECP 適用フラグを付ける (手法の導出は stdd) | `/aidd:test-perspectives` |

### Agents (サブエージェント定義)

| ファイル | 説明 |
|---------|------|
| [`design-arbiter.md`](agents/design-arbiter.md) | design-review の統合裁定エージェント (opus 固定) |
| [`refuter.md`](agents/refuter.md) | high/mid 指摘を現物に照らして反証し、耐えた指摘だけを昇格させる (sonnet)。design-review から起動 |
| [`reviewer.md`](agents/reviewer.md) | 成果物の検収用エージェント (sonnet)。PR全体のレビューは pr-review-toolkit の担当 |
| [`security-reviewer.md`](agents/security-reviewer.md) | 信頼境界を跨ぐ設計 (機微情報をファイル・ログ・キャッシュに保存する設計を含む) への STRIDE ベース脅威レビュー (sonnet)。design-review が条件起動 |
| [`source-verifier.md`](agents/source-verifier.md) | 設計書の外部検証可能な主張を信頼できる情報源と突き合わせる (sonnet, WebSearch/WebFetch)。design-review の `--verify-sources` 専用 |

### Skills (自動トリガする知見)

| ファイル | 発火条件 |
|---------|------|
| [`adr-recall/`](skills/adr-recall/SKILL.md) | アーキ変更・既存構造変更・設計判断の前 |
| [`issue-priority/`](skills/issue-priority/SKILL.md) | 優先度ラベルの付与・見直しを頼まれたとき・優先度ラベルを使うリポジトリで issue を起票するとき |

### Hooks (強制力のある運用)

各 hook の判定の詳細・限界は [hooks の運用と調査](docs/guides/hooks-operations.md#各-hook-の動作) にある。

| スクリプト | 動作 |
|---------|------|
| [`session-start.sh`](hooks/scripts/session-start.sh) | SessionStart で資産の使いどころと不明点の確認指示を注入し、superpowers 未導入を知らせる |
| [`tool-reminder.sh`](hooks/scripts/tool-reminder.sh) | Bash の git / gh を1本で判定し、作業を失う git 操作・指名しないステージ・既定ブランチへの force push と削除・重複検索なしの `gh issue create`・ホームディレクトリのパスを含むコミット・aidd が書く文書にローカルの一時パスを含むコミットなどを拒否し、テスト観点・日本語などを通知する |
| [`write-guard.sh`](hooks/scripts/write-guard.sh) | 新規ファイルのうち sandbox で読めなくなる名前を拒否する |

#### Hooks の書き込み先と無効化

書き込み先 (`~/.claude/aidd/` 配下のみ、外部送信なし)・状態ファイル・環境変数による無効化は [hooks-operations.md の同名の節](docs/guides/hooks-operations.md#hooks-の書き込み先と無効化) に移した。

### Templates (設定雛形)

| ファイル | 説明 |
|---------|------|
| [`CLAUDE.md.template`](templates/CLAUDE.md.template) | プロジェクト概要・技術スタック・コマンド・AI運用とコメントの置き場所の規約をまとめるテンプレート |
| [`settings.json.template`](templates/settings.json.template) | Claude Code 権限設定の基本構成テンプレート |
| [`sandbox-settings.json.template`](templates/sandbox-settings.json.template) | ローカル実行で権限を絞るときに `.claude/settings.json` にマージする (手順は [ローカルで権限を絞って使う](docs/guides/local-permissions.md)) |
| [`team-settings.json.template`](templates/team-settings.json.template) | チーム導入用。利用プロジェクトの `.claude/settings.json` にマージすると aidd が自動提案される |
| [`design-perspectives.md.template`](templates/design-perspectives.md.template) | `.aidd/design-perspectives.md` の出発点。可観測性・プロジェクト固有観点 (design-review の Agent 4 が読む) |
| [`check-local-paths.sh`](templates/check-local-paths.sh) / [`check-local-paths.yml.template`](templates/check-local-paths.yml.template) | 追跡しているファイルのローカルの絶対パスを CI で止める検査と、利用側の GitHub Actions の雛形 (aidd 自身の CI も同じスクリプトを実行する) |

雛形ごとの使い方と制約は [templates/README.md](templates/README.md)。

### Tips (方法論の知見)

| ファイル | 説明 |
|---------|------|
| [`superpowers-usage.md`](docs/tips/superpowers-usage.md) | superpowers スキルとの棲み分け、二重実装の回避 |

## 詳細ガイド

| ガイド | 読む場面 |
|---|---|
| [ローカルで権限を絞って使う](docs/guides/local-permissions.md) | skill を自動で動かす前の sandbox・PAT・ruleset の設定、破壊的な操作の防止と限界 |
| [利用側プロジェクトの設定](docs/guides/project-setup.md) | ディレクトリ規約、`.aidd/` のコミット方針、Issue のラベルから実装を動かす手順 (任意)、公式のレビューを PR に付ける手順 |
| [hooks の運用と調査](docs/guides/hooks-operations.md) | 各 hook の判定の詳細、状態ファイル・環境変数・無効化 |

## 依存プラグインの互換方針

- **superpowers (必須)**: `plugin.json` の `dependencies` で `superpowers@superpowers-marketplace` を宣言しており、インストール・有効化時に自動解決される (Claude Code v2.1.110+)。古いバージョン向けのフォールバックとして `session-start.sh` が `~/.claude/plugins/installed_plugins.json` の `superpowers@` エントリで導入有無を検知する (ベストエフォート、非ブロック)。`docs/tips/superpowers-usage.md` が superpowers のスキル名を参照するため、superpowers 側の破壊的変更 (スキル改名・削除) で連携が壊れても aidd 自体の commands / agents / hooks は動作する
- **pr-review-toolkit (推奨)**: 連携点は `/aidd:issue-implement` の条件付きレビュー (silent-failure-hunter) だけで、未導入なら `aidd:reviewer` のエラーハンドリング観点で代える。未導入でも aidd の全機能が動作し、PRレビューの網羅性だけが下がる

## 運用ルール

1. **1ファイル1関心事**: 各ファイルは単一トピックに集中。docs は冒頭に「いつ使うか」を明記
2. **2回ルール**: 同じプロンプトを2回以上使ったものだけ commands/skills に昇格
3. **README更新**: 資産追加時は本インデックスを更新し、`.claude-plugin/plugin.json` の `version` を上げて CHANGELOG に記録
4. **重複禁止**: superpowers・reqd・estimate・uidd・stdd・グローバル資産と被る機能は作らず、ポインタのみ記載
5. **受動ドキュメント禁止**: セッション中に効かせたい知見は docs でなく skills (自動トリガ) か hooks (強制) にする
6. **ローカルの絶対パスを書かない**: コミットするファイルにローカルの絶対パス (`/Users/<名前>/` など) を書かない。公開リポジトリで開発者のユーザー名が公開されるため。CI が `templates/check-local-paths.sh` (利用側に配る雛形と同じファイル) で検査する (手元でも `bash templates/check-local-paths.sh` で実行できる)
