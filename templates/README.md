# templates

新規プロジェクト立ち上げ時にコピーして使う雛形。

## いつ使うか

Claude Code を新しいリポジトリで使い始めるとき。

- `CLAUDE.md.template` — プロジェクトの CLAUDE.md の出発点。コメントを埋めて `.template` を外す。「コードから読み取れないことだけ書く」が原則。「AI運用」節は Issue の実装を `/aidd:issue-implement` に、Issue を使わない開発を既存 skill に案内するだけで、設計書・レビューの要否の条件は issue-implement の「レーン判定」を正として書き写さない
- `settings.json.template` — `.claude/settings.json` の出発点。read-only git 操作を許可し、機密ファイルを deny する最小構成
- `sandbox-settings.json.template` — aidd の skill をローカルで動かすとき、利用プロジェクトの `.claude/settings.json` (自分だけなら `.claude/settings.local.json`) にマージする。Bash を sandbox に入れ、通信先を GitHub と主要レジストリに、書き込みを作業ディレクトリに限り、認証情報ファイルの読み取りと危険な `gh` のサブコマンドを拒否し、`rm -rf`・`git push --force`・`git branch -D` に確認を出す。`gh` も sandbox の中で動き (macOS では `env` の `SSL_CERT_FILE` で TLS を通す。Go 1.27 以上でビルドした `gh` が要る)、対象リポジトリだけの fine-grained PAT を `GH_TOKEN` で渡す (手順は aidd の [ローカルで権限を絞って使う](../docs/guides/local-permissions.md))
- `team-settings.json.template` — チームで aidd を使うとき、利用プロジェクトの `.claude/settings.json` にマージしてコミットする。フォルダを trust したメンバーに aidd のインストールが自動提案される (`extraKnownMarketplaces` + `enabledPlugins`)
- `design-perspectives.md.template` — `.aidd/design-perspectives.md` の出発点。可観測性・プロジェクト固有観点。信頼境界のセキュリティは design-review の「セキュリティ (条件付き)」(STRIDE) が担当する
- `check-local-paths.sh` と `check-local-paths.yml.template` — 追跡しているファイルにローカルの絶対パス (`/Users/<名前>/`・`/home/<名前>/`・Claude Code の一時ディレクトリの名前の形 `-Users-<名前>-`) が入っていたら CI を落とす。`check-local-paths.sh` を利用側の `scripts/check-local-paths.sh` に、`check-local-paths.yml.template` を `.github/workflows/check-local-paths.yml` にコピーする。手元では `bash scripts/check-local-paths.sh`。出すのは file:line だけで、当たった文字列は出さない (公開リポジトリの CI のログは公開されるため)。`<USER>`・`~`・`user` などの例の名前は通す。aidd 自身の CI も同じファイルを実行する (形を分けないため写しを持たない)。制約: CI は push の後に走るので、履歴に入る前に止めるのは `.gitignore` とコミット前の hook だけ / workflow は `pull_request` と `contents: read` で動き、PR がスクリプトを書き換えれば通るので、守りたいときは CODEOWNERS で `scripts/check-local-paths.sh` と workflow を保護する / コピーは利用側の資産で、aidd を更新しても届かない (更新したら貼り直す)

使い方: `cp templates/CLAUDE.md.template <project>/CLAUDE.md` して編集。

permission の allow リストは、しばらく運用してから `/fewer-permission-prompts` で実際の利用実績に基づき拡張するのが確実。
