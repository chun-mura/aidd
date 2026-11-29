# テスト観点: コミット前にホームディレクトリのパスを止める (tool-reminder.sh)

対象: `hooks/scripts/tool-reminder.sh` の PreToolUse。git commit を含む Bash コマンドで、コミットに入るファイルの中身に、hook を実行しているユーザーのホームディレクトリのパス (`$HOME` と realpath) か、それを `/` → `-` にした形 (`-Users-<名前>`) があれば deny する (#254 の 2、#255 の 3)。

## 1. 正常系

| 観点 | 優先度 |
|---|---|
| ステージ済みのファイルに `$HOME/...` があると、`git commit -m x` が deny される | must |
| ステージ済みのファイルに `-Users-<名前>-...` の形 (`$HOME` の `/` を `-` にしたもの) があると deny される | must |
| deny の理由にファイル名と行番号が出て、ホームのパスもユーザー名も出ない | must |
| ホームのパスを含まないコミットは deny されず、返答は今までと同じ | must |
| 伏せた形 (`~/...`・`/Users/<USER>/`・`-Users-<USER>-`) は deny されない | must |

## 2. 境界値 (ECP適用)

| 観点 | 優先度 |
|---|---|
| 名前の後に英数字・`._-` が続く別名 (`$HOME` + `X`、`-Users-<名前>X`) は当てない | must |
| 大文字小文字だけが違うホームのパスも当てる | should |
| `$HOME` が `/` か1階層 (`/root`) か空のときは検査しない (コミットは通る) | must |
| `$HOME` がシンボリックリンクのとき、realpath の形も当てる | could |
| バイナリのファイル (NUL を含む) は行番号が無くても、ファイル名で deny する | could |

## 3. 異常系

| 観点 | 優先度 |
|---|---|
| ファイルを列挙する git が失敗したら、検査せずに通さず deny する (台帳と同じ fail-closed) | must |
| 検査が例外で落ちても、ほかの判定 (台帳・既定ブランチへの push の拒否) は残り、deny になる | should |
| ステージした削除 (D) は中身が無いので対象にしない | should |

## 4. 状態遷移

| 観点 | 優先度 |
|---|---|
| まだステージしていないファイルも、同じコマンドの `git add <パス> && git commit` / `git add -A` / `git add .` / `git commit -a` / `git commit -- <パス>` で入るなら検査する | must |
| 作業ツリーだけ直して再ステージしなければ、まだ deny される (インデックスを読む) | should |
| `git add` だけ (commit なし) は判定しない | must |
| PostToolUse は deny を返さない | should (台帳の既存テストと同じ形) |

## 5. 回帰

| 観点 | 優先度 |
|---|---|
| 既存の台帳の検査 (`.aidd/learnings/`) の結果が変わらない | must (既存の hook-contract-test で確認) |
| git/gh の単語を含まないコマンドは python を起動しない (早期 exit) | カバー済み |
| aidd 自身の tests/fixtures の `/home/user/` などは、CI の HOME (一時ディレクトリ) と別なので当たらない | should |

## 7. セキュリティ

| 観点 | 優先度 |
|---|---|
| deny の理由・hook のログ (`~/.claude/aidd/`) に、当たった文字列を書かない | must |

負荷・性能テストはスコープ外 (大きなコミットでの所要時間が問題になれば別途計画する)。
