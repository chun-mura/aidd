# hooks の運用と調査

[README に戻る](../../README.md) / 関連: [ローカルで権限を絞って使う](local-permissions.md) / [利用側プロジェクトの設定](project-setup.md)

## いつ使うか

aidd の hook が何を拒否するかを詳しく確かめるとき、環境変数で hook を個別に無効にしたり判定を変えたりするとき。aidd の hook は拒否だけを行い、通知の注入やファイルへの記録はしない。hook の一覧と1文の説明は README の [Hooks](../../README.md#hooks-強制力のある運用) にある。配線は [`hooks/hooks.json`](../../hooks/hooks.json)、本体は [`hooks/scripts/`](../../hooks/scripts/)。

## 各 hook の動作

### `tool-reminder.sh`

Bash の PreToolUse で git の操作だけを判定し、次のものを拒否する。未コミットの作業を失う git 操作 (`stash`・`reset --hard`・パスを指定した `checkout` (`checkout -- <path>` / `checkout .` / `checkout <path>` / `checkout HEAD <path>`)・`checkout -f`・`switch -f` / `--discard-changes`・`--staged` だけでない `restore`・`-n` の無い `clean`) と指名しないステージ (`add -A` / `-u`、`.` / `./` / `..` / `:/` のように作業ディレクトリやルートを指すパス、`commit -a`) を拒否する。既定ブランチ (push 先のリモートの `HEAD` が指す実在のブランチと、常に `main` / `master`) への force push (`--force`・`-f`・`--force-with-lease`・`+<refspec>`・`--mirror`・`--force --all`・`+:`・`heads/<既定>` のような短い書き方・`--force-w` のような省略形。refspec を省いた場合は `remote.<name>.push` と `push.default` で決まる送り先が既定ブランチなら) と既定ブランチのリモート削除 (`push --delete`・`push <remote> :<branch>`) も拒否し (送り先に `$`・バッククォートを含む force / delete / prune の push も、判定できないので拒否する)、作業ブランチへの force push と `-n` / `--dry-run` は止めない (どの操作をどこで止めるかは [local-permissions.md の「破壊的な操作をどこで止めるか」](local-permissions.md#破壊的な操作をどこで止めるか))。作業を捨てる操作と既定ブランチへの force push の拒否文は、対話中ならユーザーに確認し、確認できる相手がいない実行 (`claude -p`・GitHub Actions の claude-code-action など) ではその操作をせずに続けて、拒否されたことを dispatch 元への報告か最終報告に書くよう指示する。さらに、コミットに入るファイル (ステージ済みのものと、同じコマンドの `git add`・`git commit -a`・パス指定でステージされるもの) に、このマシンのホームディレクトリのパスがあるか、aidd が書く文書 (`.aidd/`・`docs/design|adr|test-perspectives|requirements/`) にローカルの一時ディレクトリやユーザーのホームの絶対パスがあれば `git commit` を拒否する (理由には file:行 だけを出す。列挙や展開ができない場合は検査せずに通さず拒否する)。コマンドは引用符・`&&` / `;` の連結・`#` のコメント・`if` / `then` / `do` などの制御構文・`cd`・`git -C`・前置のラッパー (`rtk` など)・`sh -c` / `eval` の文字列・git の alias を見分けて判定し、1回の起動で当たった拒否は JSON 1つにまとめて返す。コマンドに `git` の語が無ければ python を起動せずに終わる。

### `write-guard.sh`

Write・Edit・NotebookEdit の PreToolUse を1本で処理する。対象はまだ存在しないファイルだけで、既存ファイルと対象外のパスでは何も出さずに終わる。サンドボックスの読み取り拒否によく入る名前 (`.env*`・`*.pem`・`*secret*`・`*credential*` など) のファイルを新しく作ろうとしたら拒否する (作った後に git・テスト・シェルから読めなくなるため)。Claude Code には読み取り拒否の既定リストが無いので、パターンは `AIDD_UNREADABLE_NAME_PATTERNS` で利用側の設定に合わせて差し替える。この検査は読めなくなる手戻りを防ぐためだけのもので、ファイルの中身は見ないので機密の内容検査や漏えい防止ではなく、sandbox 本体の読み取り拒否 (`sandbox.filesystem.denyRead`・`permissions.deny`) の代わりにもならない。既定は名前の部分一致や前方一致 (`*secret*`・`.env.*` など) なので `secretary.ts`・`.env.example` のような通常のファイルも拒否する。自分の sandbox が部分一致で拒否していないなら、`AIDD_UNREADABLE_NAME_PATTERNS` を実際の deny 設定と同じ値 (書き方は下の [環境変数の表](#hooks-の書き込み先と無効化)) に差し替えて許可する (書いたパターンには引き続き拒否される)。

## Hooks の書き込み先と無効化

hooks は上記スクリプトをセッション中に自動実行する。ファイルには何も書き込まず、外部送信もしない (以前の版が `~/.claude/aidd/` に残した状態ファイルは使われないので、消してよい)。

拒否が合わない場合は、環境変数で個別に無効化できる (シェル環境、または settings.json の `env` で設定):

| 変数 | 効果 |
|------|------|
| `AIDD_COMMAND_WRAPPERS=<a,b c>` | `tool-reminder.sh` がコマンドの前置として読み飛ばすラッパーを追加する (カンマ区切り、1つが複数語でもよい。例 `chronic,sudo -E`)。既定は `rtk proxy`・`rtk`・`command`・`env`・`time`・`nohup`・`exec` と、行頭の `VAR=value`。一覧に無い前置の後ろのコマンドは判定されない |
| `AIDD_DISABLE_GIT_SAFETY=1` | 未コミットの作業を失う git 操作・指名しないステージ・既定ブランチへの force push と削除の拒否を止める (コミットに入るパスの検査は止めない) |
| `AIDD_DISABLE_UNREADABLE_NAME_GUARD=1` | `write-guard.sh` の読み取り拒否名の検査を止める |
| `AIDD_UNREADABLE_NAME_PATTERNS=<p1>:<p2>` | `write-guard.sh` が拒否するパターンを既定から差し替える (コロン区切りの glob)。利用側の `sandbox.filesystem.denyRead`・`sandbox.credentials.files` の値はそのまま書ける: `~/` はホーム、`/` と `//` は絶対パス、`./` と接頭辞なしで `/` を含むものは hook 入力の cwd (通常はプロジェクトルート) からの相対で、パスはそのディレクトリの下すべてにも当たる (末尾の `/`・`/**` は有っても無くても同じ。ユーザー設定の `./`・接頭辞なしの値は `~/.claude` 基準なので `~/.claude/...` と書く)。`/` を含まない名前はどの深さのファイル名とも照合し、`secrets/`・`secrets/**` のようにディレクトリと示した名前は cwd 以下のどの深さの同名ディレクトリの中にも当たる。`Read(...)` の deny ルールは `/` の意味が違うので書き換える: `Read(//abs/**)` → `/abs/**`、プロジェクト設定の `Read(/path)` → `./path`、ユーザー設定の `Read(/path)` → `~/.claude/path` (`Read(~/x)`・`Read(.env)`・`Read(secrets/**)` はそのまま) |

