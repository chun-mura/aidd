# hooks の運用と調査

[README に戻る](../../README.md) / 関連: [ローカルで権限を絞って使う](local-permissions.md) / [利用側プロジェクトの設定](project-setup.md)

## いつ使うか

aidd の hook が何を拒否・通知・記録するかを詳しく確かめるとき、hook の状態ファイルの置き場所を調べるとき、環境変数で hook を個別に無効にしたり判定を変えたりするとき。hook の一覧と1文の説明は README の [Hooks](../../README.md#hooks-強制力のある運用) にある。配線は [`hooks/hooks.json`](../../hooks/hooks.json)、本体は [`hooks/scripts/`](../../hooks/scripts/)。

## 各 hook の動作

### `session-start.sh`

SessionStart で aidd 資産の使いどころと「実装を左右する不明点は、このセッションが実際に持つ手段で確認する (対話なら AskUserQuestion、監督下なら親への返答)」を注入。superpowers 未導入を検知して警告

### `tool-reminder.sh`

`git commit` 時、直近6時間に保存した観点が無ければ、この変更の観点を出していなければ残りの実装の前に test-perspectives を出すよう促す確認 (この変更のために出し済みなら再実行を、実装が済んでいれば後追いの作成を求めない)、`gh pr/issue create・edit` 前の日本語確認、`git push` 後の PR 同期確認を1本で処理 (ここまでは非ブロック)。加えて、未コミットの作業を失う git 操作 (`stash`・`reset --hard`・パスを指定した `checkout` (`checkout -- <path>` / `checkout .` / `checkout <path>` / `checkout HEAD <path>`)・`checkout -f`・`switch -f` / `--discard-changes`・`--staged` だけでない `restore`・`-n` の無い `clean`) と指名しないステージ (`add -A` / `-u`、`.` / `./` / `..` / `:/` のように作業ディレクトリやルートを指すパス、`commit -a`) を拒否する。既定ブランチ (push 先のリモートの `HEAD` が指す実在のブランチと、常に `main` / `master`) への force push (`--force`・`-f`・`--force-with-lease`・`+<refspec>`・`--mirror`・`--force --all`・`+:`・`heads/<既定>` のような短い書き方・`--force-w` のような省略形。refspec を省いた場合は `remote.<name>.push` と `push.default` で決まる送り先が既定ブランチなら) と既定ブランチのリモート削除 (`push --delete`・`push <remote> :<branch>`) も拒否し (送り先に `$`・バッククォートを含む force / delete / prune の push も、判定できないので拒否する)、作業ブランチへの force push と `-n` / `--dry-run` は止めない (どの操作をどこで止めるかは [local-permissions.md の「破壊的な操作をどこで止めるか」](local-permissions.md#破壊的な操作をどこで止めるか))。主ツリーを別のセッションが直近に使っているときは相手ごとに1回だけ worktree への移動を促し (拒否はしない。`session_id` は resume / compact の前後で同じと保証されていない)。`gh issue create` は同じセッションで直近に同じリポジトリ (`-R` / `--repo`、無ければ cwd の `origin`) に対して `gh issue list --search` を実行していなければ拒否する。`AIDD_REQUIRED_LABEL_PREFIX` を設定すると、その接頭辞のラベルが無い `gh issue create` も拒否する。コマンドは引用符・`&&` / `;` の連結・`#` のコメント・`if` / `then` / `do` などの制御構文・`cd`・`git -C`・前置のラッパー (`rtk` など) を見分けて判定し、1回の起動で当たった判定は JSON 1つにまとめて返す。コマンドに `git` / `gh` の語が無ければ python を起動せずに終わる。

### `write-guard.sh`

Write・Edit・NotebookEdit の PreToolUse を1本で処理する。対象はまだ存在しないファイルだけで、既存ファイルと対象外のパスでは何も出さずに終わる。サンドボックスの読み取り拒否によく入る名前 (`.env*`・`*.pem`・`*secret*`・`*credential*` など) のファイルを新しく作ろうとしたら拒否する (作った後に git・テスト・シェルから読めなくなるため)。Claude Code には読み取り拒否の既定リストが無いので、パターンは `AIDD_UNREADABLE_NAME_PATTERNS` で利用側の設定に合わせて差し替える。この検査は読めなくなる手戻りを防ぐためだけのもので、ファイルの中身は見ないので機密の内容検査や漏えい防止ではなく、sandbox 本体の読み取り拒否 (`sandbox.filesystem.denyRead`・`permissions.deny`) の代わりにもならない。既定は名前の部分一致や前方一致 (`*secret*`・`.env.*` など) なので `secretary.ts`・`.env.example` のような通常のファイルも拒否する。自分の sandbox が部分一致で拒否していないなら、`AIDD_UNREADABLE_NAME_PATTERNS` を実際の deny 設定と同じ値 (書き方は下の [環境変数の表](#hooks-の書き込み先と無効化)) に差し替えて許可する (書いたパターンには引き続き拒否される)。

## Hooks の書き込み先と無効化

hooks は上記スクリプトをセッション中に自動実行する。ファイル書き込みは `~/.claude/aidd/` 配下のみで、外部送信は一切しない:

| 書き込み先 | 内容 | 書き込み元 |
|-----------|------|-----------|
| `~/.claude/aidd/main-tree.json` | 主ツリーごとの、git を実行したセッション ID と最終時刻 (失効時間を過ぎたものは削除)、警告済みの組 (相手の占有が失効したら削除) | `tool-reminder.sh` |
| `~/.claude/aidd/issue-search.json` | セッション ID とリポジトリの組ごとの、最後に `gh issue list --search` を実行した時刻 (1日を過ぎたものは削除) | `tool-reminder.sh` |
| `~/.claude/aidd/*.json.lock`、`*.json.tmp` | 上の状態ファイルを更新するときの排他ロック (空ファイル、残る) と書き込み途中の一時ファイル (置き換えで消える) | `tool-reminder.sh` |

`tool-reminder.sh` の状態記録はbest-effortで、JSONの外形・主ツリー状態の下位型や時刻が不正でも、計算済みの拒否を失わない。記録処理の例外も最終出力から隔離する。状態ロックの取得待ちは1回100msまでとし、取得できない場合は状態を変更しない（Git照会やOSのファイルI/O、hook全体の時間上限を保証する値ではない）。更新はロック内で一時ファイルを書いて原子的に置換する。状態を読めない・書けない場合に共有通知が省略されることはあるが、確認できた危険操作は拒否する。issue検索の確認に失敗した場合は従来どおり検索を要求する。

注入がノイズな場合などは、環境変数で個別に無効化できる (シェル環境、または settings.json の `env` で設定):

| 変数 | 効果 |
|------|------|
| `AIDD_DISABLE_CLARIFY_NUDGE=1` | `session-start.sh` の不明点確認指示の注入を止める。注入文は確認手段を1つに固定しないため非対話セッションでも矛盾しないが、確認自体を求めたくない自動実行では設定する |
| `AIDD_COMMAND_WRAPPERS=<a,b c>` | `tool-reminder.sh` がコマンドの前置として読み飛ばすラッパーを追加する (カンマ区切り、1つが複数語でもよい。例 `chronic,sudo -E`)。既定は `rtk proxy`・`rtk`・`command`・`env`・`time`・`nohup`・`exec` と、行頭の `VAR=value`。一覧に無い前置の後ろのコマンドは判定されない |
| `AIDD_DISABLE_GIT_SAFETY=1` | 未コミットの作業を失う git 操作と指名しないステージの拒否を止める |
| `AIDD_DISABLE_MAIN_TREE_WARNING=1` | 主ツリーの共用の警告を止める |
| `AIDD_MAIN_TREE_TTL_MINUTES=<分>` | 主ツリーの占有を有効とみなす時間 (既定 30)。これより前に git を実行したセッションは占有していないものとする |
| `AIDD_WORKTREE_DIR=<path>` | 主ツリーの共用の警告で案内する worktree の作成先 (既定 `.claude/worktrees`。相対パスは主ツリーから) |
| `AIDD_DISABLE_ISSUE_SEARCH_GATE=1` | `gh issue create` 前の重複検索の要求を止める |
| `AIDD_ISSUE_SEARCH_TTL_MINUTES=<分>` | `gh issue list --search` の結果を有効とみなす時間 (既定 30) |
| `AIDD_REQUIRED_LABEL_PREFIX=<接頭辞>` | 設定すると、`gh issue create` にこの接頭辞 (例 `priority:`) で始まる `--label` が無ければ拒否する。未設定なら判定しない (そのラベルを持たないリポジトリで起票できなくなるため既定は無効)。ラベルの選び方は `issue-priority` skill |
| `AIDD_DISABLE_UNREADABLE_NAME_GUARD=1` | `write-guard.sh` の読み取り拒否名の検査を止める |
| `AIDD_UNREADABLE_NAME_PATTERNS=<p1>:<p2>` | `write-guard.sh` が拒否するパターンを既定から差し替える (コロン区切りの glob)。利用側の `sandbox.filesystem.denyRead`・`sandbox.credentials.files` の値はそのまま書ける: `~/` はホーム、`/` と `//` は絶対パス、`./` と接頭辞なしで `/` を含むものは hook 入力の cwd (通常はプロジェクトルート) からの相対で、パスはそのディレクトリの下すべてにも当たる (末尾の `/`・`/**` は有っても無くても同じ。ユーザー設定の `./`・接頭辞なしの値は `~/.claude` 基準なので `~/.claude/...` と書く)。`/` を含まない名前はどの深さのファイル名とも照合し、`secrets/`・`secrets/**` のようにディレクトリと示した名前は cwd 以下のどの深さの同名ディレクトリの中にも当たる。`Read(...)` の deny ルールは `/` の意味が違うので書き換える: `Read(//abs/**)` → `/abs/**`、プロジェクト設定の `Read(/path)` → `./path`、ユーザー設定の `Read(/path)` → `~/.claude/path` (`Read(~/x)`・`Read(.env)`・`Read(secrets/**)` はそのまま) |

非対話・監督下のセッション (print モード、スケジュール実行、親エージェントが指示を出すサブエージェント) では、注入文の指示どおり「このセッションが持つ確認手段」を使う。人間に届く手段が無い場合は前提を最終報告に明記させる形になるため、確認そのものを止めたい場合は `AIDD_DISABLE_CLARIFY_NUDGE=1` を設定する。
