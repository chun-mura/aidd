# 利用側プロジェクトの設定

[README に戻る](../../README.md) / 関連: [ローカルで権限を絞って使う](local-permissions.md) / [hooks の運用と調査](hooks-operations.md)

## いつ使うか

aidd を入れたプロジェクトで、skill と hook が前提にするディレクトリの置き場を確かめるとき、PR に公式のレビューを付けるとき、Issue のラベルから GitHub Actions で `/aidd:issue-implement` を動かすとき、または UI の変更を確かめる手段を入れるとき。

## ディレクトリ規約

commands / hooks は cwd 相対で以下を前提とする:

| パス | 用途 |
|------|------|
| `docs/design/` | `/aidd:design-doc` の出力先 |
| `docs/adr/` | `/aidd:adr` の出力先、adr-recall スキルの参照先 |
| `docs/test-perspectives/` | `/aidd:test-perspectives` の出力先 |
| `.aidd/design-perspectives.md` | `/aidd:design-review` のプロジェクト固有観点 (任意)。`cp templates/design-perspectives.md.template .aidd/design-perspectives.md` で可観測性・ドメイン固有の観点から始められる |
| `.aidd/issue-priority.md` | issue-priority スキルの優先度ラベル名・段数 (並べた順で上位から下位)・追加の軸 (任意)。無ければ既定の `priority:P0`〜`P3` |
| `.aidd/review-dismissed.md` | design-review が読む、利用者が承認した棄却の一覧 |

### `.aidd/` のコミット方針

- **コミットする (設定と人の判断)**: `.aidd/design-perspectives.md`・`.aidd/issue-priority.md`・`.aidd/review-dismissed.md`。`.aidd/` 全体を無視すると、これらも落ちる
- 書く文章 (`docs/design/`・`docs/adr/`・`docs/test-perspectives/`・`.aidd/review-dismissed.md`) には、ローカルの絶対パスを書かず、リポジトリからの相対パスで書く。CI で止めるなら `templates/check-local-paths.sh` と `templates/check-local-paths.yml.template` を使う ([templates/README.md](../../templates/README.md))

## Issue のラベルから実装を動かす (任意)

Issue にラベルを付けると、GitHub Actions で `/aidd:issue-implement` を動かし、作業をブランチに push して、PR を作るリンクを Issue にコメントする。PR を作るかとマージするかは人が決める。Anthropic が保守している [claude-code-action](https://github.com/anthropics/claude-code-action) をそのまま使い、aidd は下の最小例だけを置く (雛形は配らない)。aidd-autopilot はこの手順に置き換えて退役した (#344)。

**private のリポジトリで、Issue とコメントを書く人を全員信頼できる場合だけ使う。** Issue の本文とコメントは、権限を許可したエージェントにそのまま渡る。aidd-autopilot にあった守りは、次のものに置き換える。

| autopilot にあったもの | 代わり |
|---|---|
| egress の許可リスト (squid) | Claude Code の [sandbox](https://code.claude.com/docs/en/sandboxing)。Bash とそこから起動したプロセスだけが、許可したホストにしか接続できなくなる。Read・Edit・Write・WebFetch・WebSearch、hooks、MCP サーバー、Claude Code 自身の通信は sandbox の外で動く (WebFetch と WebSearch は下の例で禁止する)。job 全体を絞るなら、任意で GitHub の egress firewall (下の [GitHub の egress firewall](#github-の-egress-firewall-任意)) を足す |
| コンテナの隔離 | 入れない。hosted runner は job ごとに捨てられる VM で、`container:` にしても秘密は見えたままで、egress も絞れない |
| ラベルを付けた人の確認 | workflow の `if` で `github.event.sender.login` を絞る (下の例は所有者だけ)。action 自体は書き込み権限しか見ない。組織のリポジトリでは `github.repository_owner` が組織名になり、条件が常に偽で何も起きないので、`contains(fromJSON('["login1","login2"]'), github.event.sender.login)` のように許可するアカウントを並べる |
| 1タスクあたりの USD 予算と緊急停止 | `--max-budget-usd`・`--max-turns`・job の `timeout-minutes`、Issue ごとの `concurrency`、リポジトリ変数のキルスイッチ。止め方は [止めるとき](#止めるとき) |
| レビューコメントや CI の失敗への追従 | 公式の機能に任せる。[PR が開いたあとの追従](#pr-が開いたあとの追従) |

### workflow の例

`.github/workflows/claude.yml` に置き、リポジトリの秘密 `CLAUDE_CODE_OAUTH_TOKEN` を登録して (`claude setup-token` で作る。秘密の扱いは [公式のレビューを PR に付ける](#公式のレビューを-pr-に付ける) の注意と同じ)、ラベル `claude:run` を作り、リポジトリ変数 `CLAUDE_RUN_ENABLED` を `true` にする (`gh variable set CLAUDE_RUN_ENABLED --body true`)。

```yaml
name: claude

on:
  issues:
    types: [labeled]

jobs:
  implement:
    # Only the repository owner applying the claude:run label starts Claude, and only
    # while the repository variable CLAUDE_RUN_ENABLED is 'true' (the kill switch).
    if: >-
      vars.CLAUDE_RUN_ENABLED == 'true' &&
      github.event.label.name == 'claude:run' &&
      github.event.sender.login == github.repository_owner
    # Not ubuntu-latest (Ubuntu 26.04): there the sandbox refused every command with only an
    # AppArmor profile for bwrap, and with the sysctl below the run still changed nothing.
    runs-on: ubuntu-24.04
    timeout-minutes: 30
    # One run per issue: labeling the issue again cancels the run in progress.
    concurrency:
      group: claude-issue-${{ github.event.issue.number }}
      cancel-in-progress: true
    permissions:
      contents: write
      issues: write
      pull-requests: write
      id-token: write
    env:
      BRANCH: claude/issue-${{ github.event.issue.number }}
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      # Claude Code's sandbox needs bubblewrap and socat on Linux. Ubuntu 24.04 and later
      # restrict unprivileged user namespaces with AppArmor, so lift the restriction for this
      # job; the runner VM is thrown away afterwards. (On 26.04 an AppArmor profile for bwrap
      # alone left the sandbox's seccomp helper failing: "nested userns is capability-restricted".)
      - name: Install the sandbox's dependencies
        run: |
          sudo apt-get update -qq
          sudo apt-get install -y --no-install-recommends bubblewrap socat
          sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
      - uses: anthropics/claude-code-action@v1
        with:
          claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
          github_token: ${{ github.token }}
          # aidd depends on superpowers, so its marketplace must be added too.
          plugin_marketplaces: |
            https://github.com/chun-mura/aidd.git
            https://github.com/obra/superpowers-marketplace.git
          plugins: |
            aidd@aidd
            superpowers@superpowers-marketplace
          # Bash and the processes it starts run in the sandbox and reach only these hosts.
          # The workflow pushes the branch after Claude finishes; github.com is here for git fetch.
          settings: |
            {
              "sandbox": {
                "enabled": true,
                "failIfUnavailable": true,
                "allowUnsandboxedCommands": false,
                "network": {
                  "allowedDomains": ["github.com", "api.github.com", "registry.npmjs.org"],
                  "strictAllowlist": true
                }
              }
            }
          prompt: /aidd:issue-implement ${{ github.event.issue.number }}
          claude_args: |
            --max-turns 60
            --max-budget-usd 3
            --allowedTools "Bash,Read,Edit,Write,Glob,Grep,Skill,Agent,TodoWrite"
            --disallowedTools "WebFetch,WebSearch"
            --append-system-prompt "This is a GitHub Actions run of ${{ github.repository }}: nobody can answer questions. Where a skill says to ask, state the assumption in the final report instead. When /aidd:issue-implement has finished with changes, commit them on the local branch ${{ env.BRANCH }}. Do not push and do not open a pull request: the workflow pushes the branch after you finish."
          display_report: "true"
      - name: Push the branch and link it on the issue
        if: always()
        env:
          GH_TOKEN: ${{ github.token }}
          ISSUE: ${{ github.event.issue.number }}
          RUN_URL: ${{ github.server_url }}/${{ github.repository }}/actions/runs/${{ github.run_id }}
          COMPARE_URL: ${{ github.server_url }}/${{ github.repository }}/compare/${{ env.BRANCH }}?expand=1
        run: |
          if git rev-parse --verify --quiet "refs/heads/$BRANCH" >/dev/null &&
             [ -n "$(git log --oneline "origin/${{ github.event.repository.default_branch }}..$BRANCH")" ]; then
            git push origin "$BRANCH"
            gh issue comment "$ISSUE" --body "Pushed Claude's work to \`$BRANCH\`. Review the report ($RUN_URL) and open a pull request: $COMPARE_URL"
          else
            gh issue comment "$ISSUE" --body "Claude committed nothing to push. See the report: $RUN_URL"
          fi
```

この形にした理由 (2026-12-05 に private の検証用リポジトリで確かめた。上の形をそのまま1回通し、ラベルから `/aidd:issue-implement` が test-perspectives を含めて動き、push と Issue へのリンクまで進んだ。12ターン、API 換算で約 $0.23):

- `prompt` で `/aidd:issue-implement` を渡す。この skill はモデルからは起動できない (`disable-model-invocation`) ので、`prompt` を持たない tag モードでは使われない
- `github_token` を渡すと、Claude の GitHub App を入れなくても動く。渡さず App も入っていないと、`Claude Code is not installed on this repository` で止まる
- superpowers の marketplace も足す。aidd だけを入れると依存が解決できず aidd が読み込まれず、モデルは `/aidd:issue-implement` を使わずに実装して成功で終わる (失敗にならないので、報告を読まないと気づけない)
- push は workflow の step で行う。Claude 自身の `git push` は action の中の権限の分類器に拒否された。ただし分類器は保証ではない (Bash を許し、checkout が書き込みできる token を残すので、書き方を変えた push は通りうる)。既定ブランチは [ruleset](local-permissions.md) で守る。sandbox の許可に `github.com` があるので、sandbox もこの push を止めない
- PR は人がリンクから作る。workflow の `GITHUB_TOKEN` で作った PR では、ほかの workflow (CI やレビュー) が動かない
- sandbox の設定は `settings` 入力で渡す。action はこれをユーザー設定 (`~/.claude/settings.json`) に書くので、リポジトリの設定ファイルでは効かない `strictAllowlist` も効く。`failIfUnavailable` と `allowUnsandboxedCommands: false` で、sandbox が動かないときは Bash が sandbox の外で動くのではなく拒否される (`ubuntu-latest` = Ubuntu 26.04 で bwrap の AppArmor プロファイルだけを置いたときは、実際に全部の Bash が拒否され、Claude は何もせずに報告して終わった。job は成功になるので、報告を読まないと気づけない。26.04 では下の `sysctl` にしても何も変更せずに終わり、原因は確かめていないので、`runs-on` は `ubuntu-24.04` に固定する)
- `allowedDomains` は、Bash から使うものだけにする。Claude Code 自身の API 通信は sandbox の外なので、`api.anthropic.com` は入れない (入れると、sandbox の中のコードが別の API キーでデータを送れる)。利用側で必要なもの (pip なら `pypi.org` と `files.pythonhosted.org` など) を足す。`github.com` のような広いドメインは、ドメインフロンティングなどで抜けうると公式 docs が書いている
- Ubuntu 24.04 以降は AppArmor が非特権の user namespace を制限していて、sandbox (bubblewrap) が動かない。公式 docs には bwrap 用の AppArmor プロファイルと `sysctl` の2つの方法があるが、Ubuntu 26.04 でプロファイルだけを置いたときは、sandbox の中の seccomp の補助プログラムが失敗した (`nested userns is capability-restricted`。24.04 でプロファイルだけの形は試していない)。上の `sysctl` の形が 24.04 で最後まで動いた。claude-code-action 自身も、外部の人に使わせるときは同じ `sysctl` を使っている。runner は job ごとに捨てられるので、制限を外したままにはならない
- `--max-budget-usd` は、サブスクリプションのトークン (`CLAUDE_CODE_OAUTH_TOKEN`) でも効いた。上限を $0.05 にすると、1ターン目のあと推定 $0.078 で `error_max_budget_usd` になり、job は失敗した。判定は Claude Code の推定額で、1ターン分を超えてから止まる。サブスクリプションでは請求額ではなくプランの使用量を使う
- 費用の目安: 小さな Issue で12〜19ターン・API 換算で約 $0.23〜0.32 (`/code-review` を含む)。実行の記録は job の summary にある (`display_report`)。中身を詳しく見たいときだけ `show_full_output: "true"` を一時的に足す (ログにツールの入出力がすべて出る)

注意:

- action が失敗したり `--max-turns`・`--max-budget-usd` で打ち切られたり、run が取り消されたりしても (push の step は `if: always()`)、コミットが1つでもあれば push してリンクをコメントする。PR を作る前に、リンクの横の実行の記録で最後まで進んだかを確かめる
- 同じ Issue で動かし直すと、リモートに既にある `claude/issue-<番号>` と食い違って push が失敗する。動かし直す前に、そのブランチを消すか PR にしておく
- `concurrency` は job の単位に置く。workflow の単位に置くと、同じ Issue に別のラベルを付けただけで、実行中の run が取り消される

### 止めるとき

- これから先の起動を止める: `gh variable set CLAUDE_RUN_ENABLED --body false` (キルスイッチ。実行中の run は止まらない)
- 実行中の run を止める: `gh run list --workflow claude.yml` で番号を見て `gh run cancel <run の番号>`。取り消しても push の step は動くので、それまでのコミットがあれば `claude/issue-<番号>` に push される。要らなければそのブランチを消す (同じ Issue のラベルの付け直しで `concurrency` が前の run を取り消したときも同じ)
- workflow ごと止める: `gh workflow disable claude.yml` (戻すときは `gh workflow enable claude.yml`)

### GitHub の egress firewall (任意)

job のすべての step の外向きの通信を、runner の VM の外で絞る。GitHub の [technical preview](https://github.com/github-early-access/actions-native-egress-firewall) で、仕様が変わりうる。2026-12-05 に、個人アカウントの private リポジトリで申し込みなしに使え、上の workflow がこの runner で最後まで動いた (18ターン、API 換算で約 $0.30)。

使い方は2つ:

1. 上の workflow の `runs-on: ubuntu-24.04` を `runs-on: ubuntu-24.04-firewall` に変える (`contents: read` 以上の権限が要る。上の例は `contents: write` なので満たす)
2. `.github/egress-firewall.yaml` を置く (`.github/workflows/` の中ではない)。GitHub の既定 (`github.com`・`codeload.github.com`・Actions と保存先の GitHub のホスト) に加えて、次を許す

```yaml
# Hosts that jobs on GitHub's egress-firewall runner (runs-on: ubuntu-24.04-firewall) may reach,
# besides GitHub's defaults (github.com, codeload.github.com and GitHub's Actions/storage hosts).
# Based on anthropics/claude-code-action's own .github/egress-firewall.yaml.
mode: enforce
allow:
  # Claude API (model requests with the OAuth token)
  - api.anthropic.com
  # GitHub API: the action, gh in Claude's Bash and in the push step
  - api.github.com
  # Claude Code install script and binary, fetched by the action
  - claude.ai
  - downloads.claude.ai
  # Bun release download (setup-bun in the action) and npm packages (bun install in the action)
  - release-assets.githubusercontent.com
  - registry.npmjs.org
  # apt packages bubblewrap and socat
  - azure.archive.ubuntu.com
  - archive.ubuntu.com
  - security.ubuntu.com
```

確かめたこと:

- 許可に無いホストは名前解決の段階で遮断された (`Could not resolve host`)。遮断の記録は run の summary と artifact (`firewall-decisions-<job>-<番号>`) に出る
- 上の runner での実行で遮断されたのは、Claude Code のテレメトリー (`http-intake.logs.us5.datadoghq.com`)、apt の追加のリポジトリ (`packages.microsoft.com`・`esm.ubuntu.com`)、`motd.ubuntu.com`・`ntp.ubuntu.com` で、どれも実行の結果に影響しなかった

sandbox とは重ねて使う。firewall は step の全部と Claude Code 自身の通信を絞り、sandbox は Bash の通信をさらに絞る。preview の README によると、firewall は TLS を終端するので証明書を固定するツールは動かず、policy は workflow を動かしたのと同じ ref から読まれ、`contents: read` が無いと policy は警告なしに効かない。

### PR が開いたあとの追従

レビューコメントや CI の失敗への対応は、aidd では持たず、公式の機能を使う。

- **個人プラン (Pro・Max・Ultra)**: cloud の [Auto-fix](https://code.claude.com/docs/en/claude-code-on-the-web#auto-fix-pull-requests)。PR のブランチで `/autofix-pr` を実行すると、cloud のセッションが PR を見張り、CI の失敗とレビューコメントに対応して push する。Claude の GitHub App が要る。自分のプランの使用量を使い、コメントへの返信は自分の GitHub アカウントから出る (`issue_comment` で動く workflow があると、それが動く。下の tag モードの例は所有者のコメントを通すので、返信に `@claude` が入ると動きうる)。base ブランチが進んでできた衝突には自分では反応しない
- **Team・Enterprise**: [PR Steward](https://code.claude.com/docs/en/pr-steward) (public beta)。組織の Owner が有効にすると、開いた PR の失敗した check・衝突・レビューコメントに対応する。approve とマージはしない。費用は組織の usage credits に token 単位でかかり、Owner が上限を設定するまで上限は無い

`@claude` のメンションで動かしたいときは、次の tag モードの最小例を足す。**この例は検証していない** (公式の例に、上で確かめたキルスイッチ・所有者の確認・予算を足したもの)。`prompt` が無いので tag モードになり、`github_token` を渡さないので Claude の GitHub App が要る (App の push では CI が動く)。action は bot が起動した run を既定で拒否する (`allowed_bots`)。sandbox を使うときは、上の例の `runs-on`・依存の導入の step・`settings` を同じように足す。`concurrency` は同じ Issue・PR の実行を1つずつにする。GitHub は待ちを1件しか持たないので、実行中に続けてメンションすると、間のものは取り消される。

```yaml
name: claude-mention

on:
  issue_comment:
    types: [created]
  pull_request_review_comment:
    types: [created]

jobs:
  respond:
    # Only the repository owner's comments that mention @claude, while the kill switch is on.
    if: >-
      vars.CLAUDE_RUN_ENABLED == 'true' &&
      contains(github.event.comment.body, '@claude') &&
      github.event.comment.user.type != 'Bot' &&
      github.event.comment.user.login == github.repository_owner
    runs-on: ubuntu-24.04
    timeout-minutes: 30
    concurrency:
      group: claude-mention-${{ github.event.issue.number || github.event.pull_request.number }}
    permissions:
      contents: write
      issues: write
      pull-requests: write
      id-token: write
      actions: read
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 1
      - uses: anthropics/claude-code-action@v1
        with:
          claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
          claude_args: |
            --max-turns 30
            --max-budget-usd 3
```

## 公式のレビューを PR に付ける

PR に Claude の公式のレビューを付けるときに読む。aidd はレビューの判定を自前で持たず、`/aidd:issue-implement` は手元で公式の `/code-review` を実行し、PR では下の公式のレビューが見て、マージするかは人が決める。aidd は workflow やポリシーの雛形を持たず、公式の手段をそのまま使う (保守を最小にするため。設計: [docs/superpowers/specs/2026-12-04-official-review-tools-design.md](../superpowers/specs/2026-12-04-official-review-tools-design.md))。指摘を aidd が取り込んだり、判定に使ったりはしない。

| プラン | PR のレビュー | マージの判定 |
|---|---|---|
| 個人 (Pro / Max / Ultra) | Claude Code で `/install-github-app` を実行し、レビューの workflow **だけ**を選ぶ。認証は、push できるのが自分 (と信頼する人) だけならサブスクリプションの長期トークン、それ以外は使用量の上限を設けた API キー | 人 (PR のレビューを見て決める) |
| Team / Enterprise、マネージドの Code Review を使う | 組織の Owner が Code Review を有効にし、Claude の GitHub App を入れる。Actions のレビューの workflow は入れない (既にあれば消す。二重のレビューになるため) | Claude Approvals。最初のポリシーは Claude に頼む (Claude Code に同梱の `claude-approvals` skill が公式の starter から作る)。`mode: observe` で始める |
| Team / Enterprise、マネージドを使わない | 個人と同じ `/install-github-app`。認証は Claude Console の API キー (公式の推奨) | 人 (PR のレビューを見て決める) |

手元では、どのプランでも公式の `/code-review` を使う (`/aidd:issue-implement` のレビューの段が実行する。判定には使わない)。

### 注意

- **`@claude` の workflow は入れない**: `/install-github-app` で選ぶのはレビューの workflow だけにする。生成された PR に入っているファイルを確かめる。レビューだけを選んでも、生成された PR に `.github/workflows/claude.yml` が入ることがある (2026-12-04 に aidd で確認)。入っていたら、マージの前にその PR から消す。
- **秘密は push できる人全員が取り出せる**: `pull_request` では PR のブランチのファイルで job が動くので、push できる人は秘密を取り出せる (CODEOWNERS では防げない)。サブスクリプションのトークンは、push できるのが自分 (と信頼する人) だけのリポジトリに限る。それ以外では、このキー専用の Claude Console の workspace に使用量の上限を設けた API キーを使う。push できる人を後から足すときは API キーに切り替える。Console の使用量が Actions の実行回数に合わないときや漏洩を疑うときは、秘密を消してトークンを作り直す。
- **レビューは基本的に最初の1回**: Claude のコメントが既にある PR・下書き・閉じた PR はスキップされる。後から push した差分は見ていない。コメントが付かないときは、失敗かスキップなので Actions のログを見る。
- **ボットのコメントを信頼の根拠にしない**: PR の本文や差分で誘導されうる。公式プラグインは `gh pr comment` などを使える。App は対象のリポジトリだけに入れる。
- **使用量**: 個人のプランでは、CI のレビューも手元の作業と同じ上限を使う。レビューの job は必須チェックにしない。
- **fork からの PR**: 秘密が渡らないので job は失敗する (想定内)。
- **生成物は更新が届く**: `@v1` やプラグインは次の実行で最新になる。固定したいときは action をコミット SHA で固定する。
- **Approvals で判定するとき (Team / Enterprise)**: 人の承認を残すかはポリシーの `seats` で決まる。公式の starter は、レビューが通っても1人の承認を求める。人を外すと、誘導されたレビューの結果だけでマージに至りうる。

## UI の変更を確かめる手段

`/aidd:issue-implement` の UI の検証 (画面を操作してスクリーンショットで確かめ、利用側の VRT・a11y・Storybook のテストを実行する) と、`/aidd:test-perspectives` の UI の分類 (WCAG 2.2 の値) で使う手段を選ぶときに読む。aidd は雛形を配らず、公式の手段をそのまま使う。

| 手段 | 使いどころ | 入れ方 |
|---|---|---|
| `/verify`・`/run` | アプリを起動して変更箇所を動かす | Claude Code に同梱。起動に DB や env が要るなら `/run-skill-generator` で手順を記録する ([公式](https://code.claude.com/docs/en/skills#run-and-verify-your-app)) |
| Claude in Chrome | 手元の Chrome で画面を操作し、スクリーンショット・コンソールを見る | 拡張を入れて `claude --chrome` か `/chrome`。`/login` での認証が要り、API キーや `claude setup-token` のトークンでは使えない (Actions の実行では使えない) ([公式](https://code.claude.com/docs/en/chrome)) |
| Playwright MCP | ブラウザを操作する MCP。拡張の無い環境でも使える | `claude mcp add playwright npx @playwright/mcp@latest` か、公式 marketplace の `playwright` plugin ([公式](https://github.com/microsoft/playwright-mcp)) |
| Storybook の AI 向け skills / MCP | コンポーネントの story を書く・テストする・見せる | `npx storybook automigrate skills` で `.claude/skills/` に入る。MCP サーバーも選べる ([公式](https://storybook.js.org/docs/ai/connect)) |
| `frontend-design` | 画面を新しく作るときの見た目の質 | 公式 marketplace の `frontend-design` plugin |
| Figma の公式 plugin | Figma のデザインから実装する | 公式 marketplace の `figma` plugin (Figma が保守) |
