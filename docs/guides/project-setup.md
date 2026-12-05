# 利用側プロジェクトの設定

[README に戻る](../../README.md) / 関連: [ローカルで権限を絞って使う](local-permissions.md) / [hooks の運用と調査](hooks-operations.md)

## いつ使うか

aidd を入れたプロジェクトで、skill と hook が前提にするディレクトリの置き場を確かめるとき、または PR に公式のレビューを付けるとき。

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
