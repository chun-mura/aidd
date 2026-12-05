# 利用側プロジェクトの設定

[README に戻る](../../README.md) / 関連: [ローカルで権限を絞って使う](local-permissions.md) / [hooks の運用と調査](hooks-operations.md)

## いつ使うか

aidd を入れたプロジェクトで、skill と hook が前提にするディレクトリの置き場を確かめるとき、PR に公式のレビューを付けるとき、または Issue のラベルから GitHub Actions で `/aidd:issue-implement` を動かすとき。

## ディレクトリ規約

commands / hooks は cwd 相対で以下を前提とする:

| パス | 用途 |
|------|------|
| `docs/design/` | `/aidd:design-doc` の出力先 |
| `docs/adr/` | `/aidd:adr` の出力先、adr-recall スキルの参照先 |
| `docs/test-perspectives/` | `/aidd:test-perspectives` の出力先。hook が6時間以内の更新有無を見る |
| `.aidd/design-perspectives.md` | `/aidd:design-review` のプロジェクト固有観点 (任意)。`cp templates/design-perspectives.md.template .aidd/design-perspectives.md` で可観測性・ドメイン固有の観点から始められる |
| `.aidd/issue-priority.md` | issue-priority スキルの優先度ラベル名・段数 (並べた順で上位から下位)・追加の軸 (任意)。無ければ既定の `priority:P0`〜`P3` |
| `.aidd/review-dismissed.md` | design-review が読む、利用者が承認した棄却の一覧 |

### `.aidd/` のコミット方針

- **コミットする (設定と人の判断)**: `.aidd/design-perspectives.md`・`.aidd/issue-priority.md`・`.aidd/review-dismissed.md`。`.aidd/` 全体を無視すると、これらも落ちる
- 書く文章 (`docs/design/`・`docs/adr/`・`docs/test-perspectives/`・`.aidd/review-dismissed.md`) には、ローカルの絶対パスを書かず、リポジトリからの相対パスで書く。CI で止めるなら `templates/check-local-paths.sh` と `templates/check-local-paths.yml.template` を使う ([templates/README.md](../../templates/README.md))

## Issue のラベルから実装を動かす (任意)

Issue にラベルを付けると、GitHub Actions で `/aidd:issue-implement` を動かし、作業をブランチに push して、PR を作るリンクを Issue にコメントする。PR を作るかとマージするかは人が決める。Anthropic が保守している [claude-code-action](https://github.com/anthropics/claude-code-action) をそのまま使い、aidd は下の最小例だけを置く (雛形は配らない)。aidd-autopilot はこの手順に置き換えて退役した (#344)。

**private のリポジトリで、Issue とコメントを書く人を全員信頼できる場合だけ使う。** Issue の本文とコメントは、権限を許可したエージェントにそのまま渡る。aidd-autopilot にあった次のものは無い。

| 無くなるもの | 代わり |
|---|---|
| コンテナの隔離と egress の許可リスト (squid) | 無い。ランナーは GitHub の hosted runner で、外向きの通信は制限されない。上の条件を満たすリポジトリに限る |
| ラベルを付けた人の確認 | workflow の `if` で `github.event.sender.login` を絞る (下の例は所有者だけ)。action 自体は書き込み権限しか見ない。組織のリポジトリでは `github.repository_owner` が組織名になり、条件が常に偽で何も起きないので、`contains(fromJSON('["login1","login2"]'), github.event.sender.login)` のように許可するアカウントを並べる |
| 1タスクあたりの USD 予算と緊急停止 | `--max-turns`、job の `timeout-minutes`。止めるときは workflow を無効にする |
| レビューコメントや CI の失敗への追従 | 無い。必要になったら `@claude` のメンションの workflow を足す |

### workflow の例

`.github/workflows/claude.yml` に置き、リポジトリの秘密 `CLAUDE_CODE_OAUTH_TOKEN` を登録して (`claude setup-token` で作る。秘密の扱いは [公式のレビューを PR に付ける](#公式のレビューを-pr-に付ける) の注意と同じ)、ラベル `claude:run` を作る。

```yaml
name: claude

on:
  issues:
    types: [labeled]

jobs:
  implement:
    # Only the repository owner applying the claude:run label starts Claude.
    if: >-
      github.event.label.name == 'claude:run' &&
      github.event.sender.login == github.repository_owner
    runs-on: ubuntu-latest
    timeout-minutes: 30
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
          prompt: /aidd:issue-implement ${{ github.event.issue.number }}
          claude_args: |
            --max-turns 60
            --allowedTools "Bash,Read,Edit,Write,Glob,Grep,Skill,Agent,TodoWrite"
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

この形にした理由 (2026-12-05 に private の検証用リポジトリで、部分ごとに別の実行で確かめた。marketplace を2つ入れた実行で `/aidd:issue-implement` が最後まで動き、別の実行で workflow の step による push と Issue へのコメント、リンクから作った PR で CI が動くことを確かめた。この2つを合わせた最終形を1回で通した実行はしていない):

- `prompt` で `/aidd:issue-implement` を渡す。この skill はモデルからは起動できない (`disable-model-invocation`) ので、`prompt` を持たない tag モードでは使われない
- `github_token` を渡すと、Claude の GitHub App を入れなくても動く。渡さず App も入っていないと、`Claude Code is not installed on this repository` で止まる
- superpowers の marketplace も足す。aidd だけを入れると依存が解決できず aidd が読み込まれず、モデルは `/aidd:issue-implement` を使わずに実装して成功で終わる (失敗にならないので、報告を読まないと気づけない)
- push は workflow の step で行う。Claude 自身の `git push` は action の中の権限の分類器に拒否された。ただし分類器は保証ではない (Bash を許し、checkout が書き込みできる token を残すので、書き方を変えた push は通りうる)。既定ブランチは [ruleset](local-permissions.md) で守る
- PR は人がリンクから作る。workflow の `GITHUB_TOKEN` で作った PR では、ほかの workflow (CI やレビュー) が動かない
- 費用の目安: 小さな Issue で15ターン・API 換算で約 $0.3 (`/code-review` を含む。サブスクリプションのトークンではプランの使用量を使う)。実行の記録は job の summary にある (`display_report`)。中身を詳しく見たいときだけ `show_full_output: "true"` を一時的に足す (ログにツールの入出力がすべて出る)

注意:

- action が失敗したり `--max-turns` で打ち切られたりしても、コミットが1つでもあれば push してリンクをコメントする。PR を作る前に、リンクの横の実行の記録で最後まで進んだかを確かめる
- 同じ Issue で動かし直すと、リモートに既にある `claude/issue-<番号>` と食い違って push が失敗する。動かし直す前に、そのブランチを消すか PR にしておく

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
