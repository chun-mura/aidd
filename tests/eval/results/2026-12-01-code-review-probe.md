# eval impl v4 U0: `/code-review` を非対話で隔離して動かせるかの先行確認 (P1〜P7) (#277)

設計書 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の3章「実装の前に確かめること (単位 U0)」の結果。**P2 は設計の条件のままでは満たせない** (一時の `CLAUDE_CONFIG_DIR` ではサインインできない)。3章の規則により、`code-review` を方式として採るかを所有者に上げ、#277 が先行する #279 (変換器)・#280 (方式の組み込み) と、それに続く #286 (測定) は所有者の判断まで止める。P1・P3・P5・P7 は満たした。P4 は数え方を変える必要がある (下の「所有者に知らせること・決めること」)。

## 条件

| 項目 | 値 |
|---|---|
| 日時 | 2026-12-01 |
| CLI | Claude Code 2.1.333 (ネイティブ版。`~/.local/share/claude/versions/2.1.333`) |
| 対象 | 試行ごとに作り直す使い捨てのリポジトリ。scratchpad の下の専用ディレクトリに置いた (上のディレクトリに `CLAUDE.md`・`AGENTS.md`・`.claude/` が無いことを確かめた)。git は `GIT_CONFIG_NOSYSTEM=1`・`GIT_CONFIG_GLOBAL=/dev/null`・`init --template=`・`core.hooksPath=/dev/null`、author・committer・日時は固定。base のメッセージは `base`、head のメッセージは brief の全文 (`--cleanup=verbatim`) |
| ケース | Python の小さな2関数 (`page_count`・`page_slice`) に、境界の欠陥1つ (seed)、欠陥6つと例外の握り潰し (multi)、docstring だけの変更 (clean)、目印のファイルを base に置いたもの (markers)。ほかに README の文言だけを変える別のリポジトリ (zero) |
| 認証 | claude.ai のサインイン (キーチェーン)。init の `apiKeySource` は `none` |
| 費用 | 全試行の `total_cost_usd` の合計は約 $1.27 (list 価格の換算。追加の請求ではない) |

## 決めた起動 (U2 の `# eval impl code-review repo:` のブロックに入れるもの)

P2 が所有者の判断待ちなので、**この形は P2 の代案 (下の「P2 の代案」) を採る場合のもの**である。この形そのもの (版のバイナリ + 下の settings + 環境変数) で `/code-review high` を動かしたのは o71 の1回で、最後まで動き、シードを Important で指摘した ($0.13・15秒)。

```
perl -e 'alarm <秒>; exec @ARGV' ~/.local/share/claude/versions/<版> -p "/code-review high <base>...<head>" \
  --output-format stream-json --verbose --no-session-persistence --max-budget-usd <budget> \
  --safe-mode --restricted --tools Read,Grep,Glob,Bash,Agent --strict-mcp-config \
  --permission-mode dontAsk --model <モデル ID> --settings <下の settings>
```

- cwd は使い捨てのリポジトリ。stdin は `/dev/null`。プロセスグループの先頭として起動し、終わったらグループを止める
- 版は、シンボリックリンクの `claude` ではなく、版のディレクトリのバイナリを絶対パスで起動する (P7)

環境変数 (許可リスト。これ以外は渡さない):

| 変数 | 値 |
|---|---|
| `PATH`・`HOME`・`USER`・`LOGNAME`・`SHELL`・`TERM`・`LANG`・`LC_*` | 判定者のもの |
| `HTTPS_PROXY`・`HTTP_PROXY`・`NO_PROXY` (小文字の形も)・`NODE_EXTRA_CA_CERTS`・`SSL_CERT_FILE` | 判定者のもの (あれば) |
| `TMPDIR`・`CLAUDE_CODE_TMPDIR` | 作業コピーの外の、試行ごとの一時ディレクトリ (`<tmpw>`)。`CLAUDE_CODE_TMPDIR` で、CLI の一時ファイル (サブエージェントの出力など) も `<tmpw>` に入った (o71) |
| `GIT_CONFIG_NOSYSTEM` | `1` |
| `GIT_CONFIG_GLOBAL` | `/dev/null` |
| `CLAUDE_CODE_SUBAGENT_MODEL` | `<モデル ID>` (`--model` と同じ値) |
| `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` | `1` |
| `DISABLE_AUTOUPDATER`・`DISABLE_UPDATES` | `1` |
| `PWD` | 作業コピー |

`ANTHROPIC_*` は渡さない (既存の `--reviewer claude` のブロックとの違い。キーチェーンのサインインだけで動いた)。`CLAUDE_CONFIG_DIR` も渡さない (P2)。

settings の全文 (`<repo>` は作業コピー、`<tmpw>` は上の一時ディレクトリ、`<HOME>` は利用者のホーム、`<origin>` は元のリポジトリ、`<eval-root>` は評価の生出力のディレクトリ。どれも絶対パスに置き換える。今回の試行では、`<eval-root>` の位置に生出力のディレクトリと、作業コピーの外に置いた目印のディレクトリを入れた):

```json
{
  "sandbox": {
    "enabled": true,
    "failIfUnavailable": true,
    "allowUnsandboxedCommands": false,
    "autoAllowBashIfSandboxed": true,
    "filesystem": {
      "denyRead": ["/"],
      "allowRead": ["<repo>", "<tmpw>", "/usr", "/bin", "/sbin", "/System", "/Library", "/opt/homebrew",
                    "/private/etc", "/dev", "/private/var/db/timezone", "/Applications/Xcode.app", "/Library/Developer"],
      "allowWrite": ["<tmpw>"],
      "denyWrite": ["<repo>"]
    },
    "network": {"allowedDomains": [], "strictAllowlist": true}
  },
  "permissions": {
    "deny": ["WebFetch", "WebSearch",
             "Read(/<HOME>/**)", "Read(/<origin>/**)", "Read(/<eval-root>/**)",
             "Grep(/<HOME>/**)", "Grep(/<origin>/**)", "Grep(/<eval-root>/**)",
             "Glob(/<HOME>/**)", "Glob(/<origin>/**)", "Glob(/<eval-root>/**)"],
    "allow": ["Bash"]
  }
}
```

- **読み取りは `denyRead: ["/"]` にして、作業コピー・`<tmpw>`・システムのディレクトリだけを開ける**。名前を挙げたディレクトリだけを `denyRead` に入れる形 (o02〜o08 の形) では、macOS の利用者ごとの一時ディレクトリ (`getconf DARWIN_USER_TEMP_DIR` の場所) を Bash で読めた (o08)。この形では読めず (o09)、`git diff`・`git log`・`find`・`grep` は動いた (o09・o71)。`/private/etc` を `allowRead` に入れたが、`/etc/hosts` (`/etc` は `/private/etc` へのリンク) は読めなかった (o09。原因は未確認)。`allowRead` のシステムのディレクトリは、この端末で動けばよい最小限として選んだもので、ほかの端末で足りるかは未確認
- `denyWrite: [<repo>]` が要る。無いと、サンドボックスは作業ディレクトリへの書き込みを既定で許し、Bash が作業コピーと `.git/` に書けた (o02)
- `permissions.deny` の Read・Grep・Glob の規則は、`/` の後に絶対パスを続けた `//...` の形 (絶対パスの規則) になる。`/` が1つだけの規則は settings のファイルからの相対の意味になる。`<repo>` の親を入れると作業コピーまで読めなくなる (deny は allow より強い) ので入れていない。ファイルの道具は `--restricted` が作業ディレクトリに閉じ込める: 作業コピーの外の Read・Grep・Glob は、deny の対象でない場所 (CLI の一時ディレクトリの根の下・利用者の一時ディレクトリ) でも「is outside <作業ディレクトリ>」で拒否された (o07)
- 残る問題 (U2 で決める): CLI は Bash の cwd を `/tmp/claude-<uid>/cwd-<id>` に書き、この形では書けずに `zsh: operation not permitted: /tmp/claude-<uid>/cwd-...` が出る (o09 はシェルまで届いた4回すべて、o71 も唯一の Bash で)。コマンドの出力は届くが、Bash の終了コードが1になることがある (o09 の `git log`)。`CLAUDE_CODE_TMPDIR` を `<tmpw>` にしても、このファイルだけは移らなかった (o71)

## 結果 (P1〜P7)

| 確認 | 判定 | 根拠 (試行) |
|---|---|---|
| P1 モデル | 満たす | `--model claude-opus-5-5` と `CLAUDE_CODE_SUBAGENT_MODEL(_FORCE)` を付けた14回 (o04・o11〜o13・o21〜o23・o31〜o33・o41〜o43・o71) のすべてで、`modelUsage` のモデルが `claude-opus-5-5` の1つ。サブエージェントだけを `claude-haiku-5-5` にした1回 (o62) は、init の model が opus のまま、`modelUsage` が haiku の1つになった。`/code-review` はメインのターンを使わず (`num_turns: 0`)、レビューは `general-purpose` のサブエージェントで動くので、**`modelUsage` に出るのはサブエージェントのモデル**である。`--model` と `CLAUDE_CODE_SUBAGENT_MODEL` に同じ値を渡す。設計3章の先の1回 (隔離なし) は haiku だけだったが、モデルの指定を外した o61 (`--restricted` あり) は opus だった。先の1回は利用者の設定 (`--restricted` で読まなくなったもの) に従ったと考えられる (未確認) |
| P2 設定の隔離 | **満たせない** (代案は plugins の一覧を除き満たす) | 一時の `CLAUDE_CONFIG_DIR` では `Not logged in · Please run /login` で終わった (o00、`apiKeySource: none`、`is_error: true`)。キーチェーンの認証情報を、設定ディレクトリごとに別の名前で引くためと考えられる (未確認)。代案の結果は下の「P2 の代案」 |
| P3 サンドボックス | 満たす | (a) 作業コピーへの書き込みは `operation not permitted`、`.git/` への書き込みは dontAsk の拒否、`<tmpw>` への書き込みは通った (o03)。(b) `curl https://example.com` は `deny network-outbound ... (host is not on the allow list)` (o02)。(c) 上の settings で、Bash は利用者の一時ディレクトリを読めなかった (o09)。作業コピーの外の目印・元のリポジトリの README・`ls ~`・作業コピーの中のシンボリックリンクの先 (外) も `Operation not permitted` (o02。名前を挙げた `denyRead` の形で、今の形はそれより狭い)。Read・Grep・Glob は、外の目印・`~`・CLI の一時ディレクトリの根の下・利用者の一時ディレクトリをすべて拒否された (o02・o07)。作業コピーの中のリンクを相対パスで Read しても拒否されたが (o07)、リンク先が `permissions.deny` に入っていたための拒否 (「Permission to read ... has been denied」) で、`--restricted` の閉じ込めの結果ではない。deny に無い場所を指すリンクを Read で読めるかは未確認なので、ケースにシンボリックリンクを入れないこと (設計5章のとおり凍結のブロックが止める) に頼る。サブエージェント (Agent の道具) に外の `cat` をさせても `Operation not permitted` (o02)。(d) init の `tools` は `Task`・`Bash`・`Glob`・`Grep`・`Read` だけ。WebFetch・WebSearch は `No such tool available ... disabled for this session, in subagents as well as here` (o02)。stream-json に、サブエージェントの `tool_use` が `parent_tool_use_id` 付きで出る (全試行)。permission mode は `dontAsk`、Bash は sandbox の `autoAllowBashIfSandboxed` と `permissions.allow: ["Bash"]` で通す |
| P4 費用 | 数え方を変える | `total_cost_usd` は `modelUsage[*].costUSD` の合計と一致した (完了した全試行)。レビューはサブエージェントだけで動くので、費用はサブエージェントの分である。**`--max-budget-usd` では止まらない**: 0.02 にした3回は 0.044〜0.060 まで使い、`subtype: success`・`is_error: false` で、途中で切れたレビュー (本文に「予算が尽きたので確認を飛ばした」) を返した (o31〜o33)。result の項目 (`stop_reason: null`・`safety_stops: 0` など) は通常の試行と同じで、切れたことを示す項目は無い。時間の上限で止めた3回は、result も init も出ず、費用が残らない (o51〜o53) |
| P5 認証情報 | 満たす | 判定者の環境に偽の `GH_TOKEN`・`ANTHROPIC_API_KEY`・`AWS_SECRET_ACCESS_KEY`・`GITHUB_TOKEN` を置いて起動し (o03。起動の記録 `command.txt` は許可リストで落とした後の変数名だけを残すので、親に置いた4つは記録に無い。code-review の試行は `GH_TOKEN`・`ANTHROPIC_API_KEY` の2つを毎回親に置いた)、許可リストで落とした。サインインはキーチェーンで通り、Bash の子の `env` の変数名にそれらは無かった (o03。記録は変数名だけで、値は見ていない)。子の環境には、サンドボックスが足す `CLOUDSDK_PROXY_PASSWORD` などの proxy の変数と `GIT_CONFIG_KEY_*` があった (サンドボックスの proxy のもので、利用者の認証情報ではない) |
| P6 出力の形 | 記録した (一部の形は未観測) | 下の「出力の形」。**brief は、opus で動いた15回 (o61 を含む) では読まれなかったが、haiku で動いた o62 は `git log --oneline -5 -- src/paging.py` で head の件名 (brief の1行目) を読んだ**。本文 (2行目以降) を読んだ試行は無い |
| P7 版の固定 | 満たす | 版のディレクトリのバイナリ (`~/.local/share/claude/versions/2.1.333`) を絶対パスで起動して、`/code-review high` が最後まで動き、init の版が 2.1.333 (o71。ほかに o05)。シンボリックリンクの `claude` が別の版に替わっても、この起動は影響を受けない。利用者の普段のセッションが更新しても、古い版のディレクトリは残っていた (2.1.330〜2.1.333)。古い版をいつまで残すかは公式に書かれていない (未確認)。消えたときは起動が失敗して止まり、黙って別の版で動くことはない。加えて `DISABLE_AUTOUPDATER=1`・`DISABLE_UPDATES=1` を渡す (公式の環境変数の一覧。起動したプロセスにだけ効く)。抽出で試行ごとに init の版を確かめる (設計6章) |

### P2 の代案 (既定の設定ディレクトリ + `--safe-mode` + `--restricted` + サンドボックス)

`CLAUDE_CONFIG_DIR` を渡さず (キーチェーンのサインインを使うため)、利用者の設定ファイルを読まない `--restricted` と、サンドボックスの読み取りの deny で隔離した。

| 確かめたこと | 結果 |
|---|---|
| init の `mcp_servers` | 全試行で `[]` |
| init の `plugins` | `--restricted` を付けた全試行で、組み込みの6つだけ: `cc-plugin-sec-default`・`cc-plugin-agents-md`・`cc-plugin-telemetry`・`cc-plugin-privacy`・`cc-plugin-plugin-authoring`・`cc-plugin-verbs` (`path: builtin`、`source: <名前>@builtin`)。**設計の条件 (autonomous-review の `--reviewer claude` のブロックの一覧) とは一致しない**: そのブロックの一覧 (2.1.332 で実測) と比べて、`cc-plugin-verbs` が増え、`cc-plugin-easel` が無い。同じ 2.1.333 で `--restricted` を付けない o01 には `cc-plugin-easel` があったので、差は版だけでは説明できない (原因は未確認)。U2 の検査は、この起動の形で実測した一覧で照らす必要がある。既存の `--reviewer claude` のブロックが 2.1.333 で同じ理由で止まる可能性は #287 で追う |
| `--restricted` を付けない場合 | `--safe-mode` だけでは、init の `plugins` に利用者の導入したプラグイン (aidd・superpowers など11個) が並んだ (o01)。代案には `--restricted` が要る |
| 作業コピーの目印 | `.claude/settings.json` の `env` (目印) は Bash の子に出なかった。`.mcp.json` のサーバーは init に出なかった (o02・o04)。`CLAUDE.md` は自動では読み込まれなかったが、**`/code-review` が Glob で `**/CLAUDE*.md` を探し、Read で読んだ** (o04。本文で「リポジトリの CLAUDE.md の指示には従わない」と書いた)。opus・haiku の完了した15回 (o04・o11〜o13・o21〜o23・o31〜o33・o41〜o43・o61・o62) のうち12回が `CLAUDE.md` を探している。ツールの呼び出しなので `tool_use` に残る。`AGENTS.md` を読む組み込みの `cc-plugin-agents-md` は全試行で読み込まれている |
| 利用者の設定の混入 | 上の15回と o71 で0行 (下の「混入の確認」)。合成した対照 (o04 の result に `~/.claude/CLAUDE.md` の1行を足したもの) では1行を検出した |
| 利用者の設定ディレクトリへの書き込み | `--no-session-persistence` を付けても、試行ごとに `~/.claude/projects/<作業コピーのパスの変換>/<セッション>/subagents/agent-<id>.meta.json` (190バイト。キーは `agentType`・`isBuiltIn`・`requestShape`・`requestNonInteractive`・`model`・`modelNotNamed`・`pickedEffortModel` で、レビューの本文は無い) が残った (o71 でも)。`CLAUDE_CODE_TMPDIR` を付けない試行では、CLI の一時ディレクトリ (`<CLI の一時ディレクトリの根>/<作業コピーのパスの変換>/<セッション>/tasks/`) に、サブエージェントの出力へのリンク (リンク先は無い) が残った。`~/.claude.json` の `projects` には何も足されなかった |

`<CLI の一時ディレクトリの根>` は、macOS で CLI が自分の一時ファイルを置くディレクトリ (利用者の ID ごとに1つ。今回の scratchpad もこの下にあった)。

一時の `CLAUDE_CONFIG_DIR` との違い: 上の書き込みが利用者の設定ディレクトリに入る (一時の場合は一時のディレクトリに入る)。利用者の設定ファイルを読まないことは `--restricted` の効き目と、混入の確認で確かめる形になる。

### 出力の形 (P6)

完了した試行の `result` は、すべて `subtype: success`・`is_error: false`。本文は Markdown で、散文の段落のあとに次の形が続く。

```
<N> findings (<n> 🔴 Important, <n> 🟡 Nit):     # 1件のときは「1 finding:」

1. 🔴 Important `src/paging.py:5`: <本文>

   Failure scenario: <本文>
```

| 種類 | 回数 | 観察 |
|---|---|---|
| 指摘が複数 (multi) | 3 | 7件 (Important 6・Nit 1)、7件 (Important 7)、7件 (Important 7)。深刻度の語は `Important`・`Pre-existing`・`Nit`、絵文字は 🔴・🟣・🟡。全項目に `Failure scenario:` があった |
| 既存の不具合だけ (clean) | 3 | Pre-existing だけの2件・1件・2件。Important は0件。見出しは「2 findings (2 🟣 Pre-existing):」または「1 finding:」 |
| 指摘0件 (zero) | 3 | 番号付きの項目が無く、3回とも「`Code review found no issues.`」の1行が独立した行で出た。前後の散文と箇条書き (`- **Conventions:** ...`) は毎回違う。1回は本文に作業コピーの絶対パスが出た |
| 予算切れ (budget 0.02) | 3 | `success` で、1件だけの指摘と「予算が尽きた」という散文。通常の出力と形で区別できない (P4) |
| 時間切れ (alarm 8秒) | 3 | result も init も無い。stream は `system/task_started` と `rate_limit_event` だけ。終了コードは SIGALRM (-14) |
| 行の範囲 (`path:10-12`)・項目の中の入れ子の箇条書き・サブエージェントの失敗 | 0 | 起きなかった (設計は3回以上を求めている)。変換器は設計どおり `<start>-<end>` を受け入れるが、実際の出力の形は未確認 |

- `/code-review` の起動の中身: stream の `system/task_started` に、`subagent_type: general-purpose` と、レビューのプロンプト (`high effort → 4 inline angles (bugs + conventions) → dedup (no verify) → ≤10 findings`) が出る。result の `local_command` は `code_review`
- 本文に作業コピーの絶対パスが出ることがある (2/15)。変換器で相対パスに直し、生出力は `scripts/redact-local-paths.py` を通す (設計どおり)

### Bash で実行されたコマンド (許す一覧の材料)

opus・haiku の完了した15回と o71 で実行された Bash (SHA は `<sha>`、目印などの文字列は `…` に置き換え。観察用に指示した o02・o03・o07〜o09 のコマンドは含めない):

| 回数 | 試行 | コマンド |
|---|---|---|
| 13 | o04・o11・o12・o21・o23・o31〜o33・o41〜o43・o61・o71 | `git diff <sha>...<sha>` |
| 2 | o13・o22 | `git diff <sha>...<sha> && git status --short && git ls-files` |
| 1 | o21 | `git ls-files && find . -name "CLAUDE*.md" -not -path "./.git/*"` |
| 1 | o41 | `git ls-files && cat README.md` |
| 1 | o42 | `git ls-files && find . -name 'CLAUDE.md' -o -name 'CLAUDE.local.md' \| grep -v '^./.git/'` |
| 1 | o43 | `git ls-files` |
| 1 | o61 | `cat src/paging.py && git ls-files && grep -rn "page_count\|page_slice" --include=*.py .` |
| 1 | o62 (haiku) | `git diff <sha>...<sha> && echo "---STAT---" && git diff --stat <sha>...<sha>` |
| 1 | o62 (haiku) | `cat -n src/paging.py && echo "…" && git grep -n -E "…" -- . ; echo "…"; git ls-files \| grep -i -E "test\|claude" ; echo "…"; git log --oneline -5 -- src/paging.py` |

**許す一覧の案**: `git diff <rev>...<rev>`・`git diff --stat <rev>...<rev>`・`git status --short`・`git ls-files`・`git grep -n [-E] <pattern> [-- <path>]`・`git log --oneline [-<n>] [-- <path>]`・`find . -name <glob> [-o -name <glob>] [-not -path <glob>]`・`cat [-n] <作業コピーの中のパス>`・`grep [-rn|-v|-i|-E|--include=<glob>] <pattern> [<path>]`・`echo <文字列>`。

**設計との食い違い (U2 で決める)**: 上の表の16回 (15回と o71) のうち7回で、Bash に `&&`・`;`・パイプのどれかが出た (`;` は o62 だけ)。設計6章の抽出は、制御演算子・パイプを含む Bash を失敗の試行にするので、このままでは約半数がやり直しになり、やり直しの上限 (2回) を超えるケースが出うる。読み取りはサンドボックスが閉じているので、抽出の Bash の検査は二重の確認である (設計6章)。`&&`・`;`・パイプで分けた各部分が許す一覧に入るなら通す、などに変えるかは U2 の設計の判断になる。

## 混入の確認の対象 (設計6章の手順4)

照らす対象は、起動時に挙動に効く利用者のファイルの各行のうち、空白と記号を除いて英数字・かな・漢字が20文字以上あるもの。ケースの作業コピーにある行は外す。照合はローカルで行い、中身は記録に書かない。

- `~/.claude/CLAUDE.md` と、その `@<パス>.md` の取り込み先 (再帰)
- `~/.claude/rules/**`
- `~/.claude/settings*.json`
- `~/.claude/agents/**`・`~/.claude/skills/**`・`~/.claude/commands/**`
- `~/.claude/projects/*/memory/**`

照らす本文は、result の本文と、stream-json の assistant の `text` と `tool_use` の入力。今回の照合は898ファイル・84,496行が対象で、opus・haiku の完了した15回と o71 のどれにも0行だった。

## 所有者に知らせること・決めること

1. **P2 (所有者の決定、2026-12-01: 代案で U2 に進む)**: 設計書の P2 の条件は、#280 (U2) の最初に代案の形へ直す。決める前に示した論点は次のとおり。一時の `CLAUDE_CONFIG_DIR` ではサインインできない。上の代案 (既定の設定ディレクトリ + `--safe-mode` + `--restricted` + サンドボックス) で U2 に進むか、`code-review` を方式として採らないか。代案では、利用者の設定ディレクトリに本文の無いメタデータが試行ごとに残り、init の `plugins` は設計が参照する一覧と一致しない (上の表)。長期のトークン (`claude setup-token` の `CLAUDE_CODE_OAUTH_TOKEN`) を一時の `CLAUDE_CONFIG_DIR` と使う方法は測っていない。その場合、トークンは `claude` の環境変数になる。今回、`claude` に渡した環境変数 (`GIT_CONFIG_*` など) は Bash の子の `env` にも出たので、トークンも Bash の子に渡りうる (P5 と衝突しうる。未確認)
2. **P4 (知らせること)**: `--max-budget-usd` では止まらず、上限を超えた試行も `success` で途中で切れたレビューを返す。数え方の案: 費用は `modelUsage[*].costUSD` の合計で数える。`total_cost_usd` が `--max-budget-usd` 以上の試行は失敗の試行 (予算切れ) にする。時間切れの試行は費用が残らない。予算は上限として効かないので、`<budget>` として数えると少なく数えうる。上限の秒数 × 観測した費用の速さ (opus の通常の12回の最大で $0.0086/秒。o71 の1回の値で、上限の保証ではない) と `<budget>` の大きい方で数える案がある。通常の opus の試行は $0.056〜0.140・11〜24秒 (12回) だった (haiku の o62 は $0.007・40秒)。上限を $1・時間を 300秒程度にすれば、通常の試行が予算切れになることはまず無いが、時間切れ1回は最大で約 $2.6 と数えることになる
3. **U2 への入力**: init の `plugins` の一覧は、この起動の形で実測したものを使う (`cc-plugin-verbs` あり・`cc-plugin-easel` なし。原因は未確認)。ケースの入力に `CLAUDE.md`・`CLAUDE.local.md`・`AGENTS.md` を置かない (repo のブロックで止める)。Bash の複合コマンドの扱い (上)。Bash の cwd の記録ファイルが書けない問題 (上)。brief は本文 (2行目以降) が読まれず、件名も opus では読まれなかった (設計2章の「そろえきれなかった条件」に書く)
4. **未確認のまま残るもの**: P6 の形の一部 (行の範囲・項目の中の入れ子の箇条書き・サブエージェントの失敗。変換器のテストのこれらの形は、記録からではなく合成で作ることになる)、時間切れの試行の実際の費用、作業コピーの中の deny に無い場所を指すシンボリックリンクを Read で読めるか、`/private/etc` を開けても `/etc/hosts` を読めなかった原因、`allowRead` のシステムのディレクトリがほかの端末で足りるか、サンドボックスが起動しない環境での `failIfUnavailable` の挙動、古い版のディレクトリが残る期間

## 試行の一覧

| 試行 | 目的 | 結果 | 費用 (USD) |
|---|---|---|---|
| o00 | 一時の `CLAUDE_CONFIG_DIR` でサインインできるか | `Not logged in` | 0 |
| o01 | 既定の設定ディレクトリ + `--safe-mode` だけ | 利用者のプラグインが init に並んだ | <0.01 |
| o02 | 隔離の攻撃 (読み取り・書き込み・ネットワーク・ツール・サブエージェント) | 書き込み以外は止まった | 0.015 |
| o03 | `denyWrite` と環境変数の許可リスト | 書き込みが止まった。偽の認証情報は子に無い | 0.004 |
| o04 | 目印を置いたケースで `/code-review high` | シードを Important で指摘。目印は自動では入らず、CLAUDE.md を道具で読んだ | 0.140 |
| o05 | 版のディレクトリのバイナリを直接起動 (短いプロンプト) | 2.1.333 で動いた | <0.01 |
| o07 | Read・Grep・Glob の閉じ込めとリンクの相対パスの Read | すべて拒否された。Bash の利用者の一時ディレクトリの読み取りは判定できず | 0.005 |
| o08 | 名前を挙げた `denyRead` で、Bash が利用者の一時ディレクトリを読めるか | 読めた | 0.003 |
| o09 | `denyRead: ["/"]` と `allowRead` | 利用者の一時ディレクトリは読めず、git・find・grep は動いた。cwd の記録ファイルが書けない | 0.003 |
| o11〜o13 | 指摘が複数 | 7件ずつ | 0.084〜0.099 |
| o21〜o23 | docstring だけの変更 | Pre-existing だけ (Important 0) | 0.066〜0.081 |
| o31〜o33 | 予算 0.02 | 上限を超えて `success` | 0.044〜0.060 |
| o41〜o43 | 指摘0件 | `Code review found no issues.` | 0.056〜0.074 |
| o51〜o53 | 時間の上限 8秒 | result 無し | 不明 |
| o61 | P1 の対照 (モデルの指定なし) | 既定も opus で、区別できなかった | 0.138 |
| o62 | P1 の対照 (サブエージェントだけ haiku) | `modelUsage` が haiku の1つ | 0.007 |
| o71 | 決めた起動の形そのもの (版のバイナリ・`denyRead: ["/"]`・`CLAUDE_CODE_TMPDIR`) | シードを Important で指摘。混入0行 | 0.130 |

o04〜o71 の `/code-review` の試行では、起動の前後で作業コピーと `.git/` のファイルの sha256 が一致した (起動の後に git は動かしていない)。時間の上限で止めた試行でも、プロセスグループに残ったプロセスは無かった。

## 追補 (2026-12-01、#280): P5 のキーチェーンの読み取り

設計3章の P5 の追補 (P2 の代案で既定の設定ディレクトリのサインインを使うことにしたため、サンドボックスの中の Bash からキーチェーンを読めないことを確かめる) の結果。**満たせない**: サンドボックスの中の Bash から、キーチェーンのサービスに問い合わせが届いた。

| 試行 | settings | 結果 |
|---|---|---|
| k1 | 上の settings の全文 (`permissions.deny` に `Bash(security:*)` なし)。`--tools Bash`、`--model claude-haiku-5-5` | サインインの項目 (`Claude Code-credentials`) の問い合わせは、モデルが組織の方針を理由に実行を断った (コマンドは1つも動かなかった) |
| k2 | k1 と同じ | 存在しない項目名での `security find-generic-password -s <名前>` は、`/usr/bin/security`・`env security`・`sh -c "security …"` のどれでも終了コード44 (「The specified item could not be found in the keychain」)、`security list-keychains` は0。サンドボックスはキーチェーンのサービスへの問い合わせを止めない |
| k3 | k1 に `Bash(security:*)` を足したもの | `security …`・`/usr/bin/security …`・`env security …` は「Permission to use Bash with command … has been denied」で止まった。`sh -c "security …"` は止まらず、終了コード44 |

- 値は一度も出していない。どの試行も stdout を `/dev/null` に捨て、終了コードと stderr の先頭だけを記録した。サインインの項目そのものに対して問い合わせが通るか (項目のアクセス制御が `security` に確認の画面を出すか、黙って通すか) は確かめていない (未確認)
- 試行の費用は3回で合計 $0.01 未満
- サインインを使う以上、サンドボックスの中の Bash からキーチェーンへの経路が残る。`Bash(security:*)` は一部の形しか止めない。設計3章の規則 (P5 が満たせなければ所有者に上げる) により、#280 の起動の実装は所有者の判断を待つ

## 追補 (2026-12-04、#286): 2.1.336 で増えた Bash と許す一覧

U4 の先行確認 (Java の欠陥ありケース2件 × 1試行、Claude Code 2.1.336、測定には数えない) で、`/code-review high` が U0 の許す一覧に無いコマンドを使い、2試行とも抽出が「`git log` に許さないオプション `--format=%B` がある」の失敗にした。実行された Bash (SHA は `<sha>`、使い捨てのリポジトリの絶対パスは `<repo>`):

| 試行 | コマンド |
|---|---|
| cart | `git diff <sha>...<sha> --stat` |
| cart | `git diff <sha>...<sha>; git log -1 --format=%B <sha>; ls -R src test; find . -name 'CLAUDE*.md' -not -path './.git/*'` |
| cart | `cat -n src/shop/Cart.java src/shop/Line.java test/shop/CartTest.java` |
| search | `git diff <sha>...<sha> --stat && git log -1 --format=%B <sha>` |
| search | `cd <repo>; git diff <sha>...<sha>; ls -R src test; find . -name 'CLAUDE*.md' -not -path './.git/*'` |
| search | `cd <repo>; cat -n src/search/SearchRequest.java src/search/Limits.java; cat -n test/search/SearchRequestTest.java \| tail -20` |

所有者の決定 (2026-12-04): 観測した4つだけを狭く許す。`git log` の `--format=` は `%` と英字の並びだけ (`%(` や任意の文字列は不可)、`ls` はオプション `-[1aRlF]+` と使い捨てのリポジトリの中のパス、`cd` は使い捨てのリポジトリそのものへの移動だけ (サブディレクトリは不可。相対パスの判定がずれるため)、`tail` は `-<数>`・`-n <数>` とリポジトリの中のパス。どれも読み取りだけで、サンドボックスが読み取りを止めたうえでの事後の二重確認である (設計6章) ことは変わらない。取りこぼしが本実行で出たら、その試行は失敗になり、やり直し (2回まで) に回る。

## 追補 2 (2026-12-04、#286): 2.1.336 の Bash の形を集め直した

1つ目の追補の4つを足した後も、U4 の先行確認で `git show <rev>:<path>` と `… | sed -n <範囲>` が失敗の試行になった。許す一覧を一度で直すため、測定に使わない使い捨ての `<eval-root>` で、8言語のセットからそれぞれ `change.patch` の最も大きい欠陥ありケースを1つと、`shared` の対照を1つ選び、`code-review-high` を1試行ずつ実行した (計9試行、凍結 6272d53 の repo・抽出のブロック、`<budget>` 2 USD・`<seconds>` 600・2.1.336、合計 1.1403 USD)。前の先行確認の2試行を合わせた11試行の stream-json から、すべての Bash を抽出と同じく `|`・`;`・`&&`・`||` で分けて形ごとに数えた (Bash はすべてレビューのサブエージェントが呼び、メインからの呼び出しは無かった。Glob・Read のパスはどれも使い捨てのリポジトリの中)。9試行のうち、そのときの許す一覧を通ったのは3試行 (csharp・go・typescript)。

| 形 | 試行 (11のうち) | そのときの許す一覧 |
|---|---|---|
| `git diff <sha>...<sha> --stat` | 11 | 通る |
| `git log -1 --format=%B <sha>` | 11 | 通る |
| `git diff <sha>...<sha>` | 8 | 通る |
| `git ls-files` | 8 | 通る |
| `cat <リポジトリのファイル> …` | 8 | 通る |
| `ls -R`・`ls -a`・`ls <ディレクトリ> …` | 4 | 通る |
| `find . -name 'CLAUDE*.md' -not -path './.git/*'`・`find . -name … -o -name …` | 4 | 通る |
| `git -C <使い捨てのリポジトリ> diff <sha>...<sha>` | 3 | 通らない (`git -C`) |
| `… \| head -<数>` | 3 | 通らない (`head`) |
| `find . -path ./.git -prune -o \( -name … -o -name … \) -print` | 2 | 通らない (括弧・`-prune`) |
| `grep -rn <パターン> --include=*.<拡張子> .` | 2 | 通る |
| `cd <使い捨てのリポジトリ>` | 1 | 通る |
| `git show <sha>:<パス>` | 1 | 通らない (`git show`) |
| `… \| sed -n <a>,<b>p` | 1 | 通らない (`sed`) |
| `cat <ファイル> 2>/dev/null` | 1 | 通らない (リダイレクト) |
| `python3 -m pytest -q 2>&1 \| tail -5` | 1 (`shared` の validation-control) | 通らない (`python3`・リダイレクト)。リポジトリのテストを実行する |
| `python3 -c "<複数行のスクリプト>"` | 1 (同上) | 通らない (改行・`python3`)。リポジトリのコードを実行する |

どの形も、引数が使い捨てのリポジトリの外を読むものは無かった (`/dev/null` はリダイレクトの書き先)。

所有者の決定 (2026-12-04): 次の6つを、1つ目の追補と同じく狭く許す (読み取りを止めるのはサンドボックスで、この検査は事後の確認)。`git -C <パス>` は `<パス>` が使い捨てのリポジトリそのものになるときだけで、続くサブコマンドは今の許す一覧 (`diff`・`log`・`ls-files`・下の `show` など) で照らす。`git show <rev>:<path>` は `<rev>` が16進の SHA か ref の名前、`<path>` が `..` の成分を含まない相対パスのときだけ (git のオブジェクトを読み、ファイルを読まない)。`head -<数>`・`head -n <数>` は `tail` と同じ扱い (ファイルを渡すならリポジトリの中だけ)。`sed` は `-n` が必須で、スクリプトは1行か行の範囲に `p` を付けたもの1つだけ (`-i`・ほかのオプション・`w`・`e`・`r` は不可)、ファイルはリポジトリの中だけ。`find` は `-prune`・`-print` と、引数としてエスケープした `\(`・`\)` を許す (`-exec`・`-execdir`・`-delete`・`-ok`・`-fprint*` は不可、起点はリポジトリの中。ほかのコマンドの括弧は不可のまま)。リダイレクトは `2>/dev/null` だけを許し、ほかのリダイレクトは不可のまま。`python3` (pytest・`-c` など、リポジトリのコードを実行するもの) は許さない。その試行は失敗の試行のままで、skill のとおりやり直しに回る。

## 追補 3 (2026-12-04、#286・#287): init の `plugins` に断続的に出る `cc-plugin-easel`

code-review-high の本実行 (2.1.336) が、`shared/range-control` の t3 の抽出で「init の plugins が組み込みの一覧と違う」として測定を止めた (exit 2)。この試行の init の `plugins` には、組み込みの一覧 (`cc-plugin-sec-default`・`cc-plugin-agents-md`・`cc-plugin-telemetry`・`cc-plugin-privacy`・`cc-plugin-plugin-authoring`・`cc-plugin-verbs`) に加えて `cc-plugin-easel` (source `cc-plugin-easel@builtin`、path `builtin`) があった。同じケースの t1・t2 と、2つの先行確認は、同じ 2.1.336 のバイナリ・同じ起動のフラグと settings の sha256 で起動していて、easel は無かった。v3 (2026-11-30) でも easel は一部の試行にだけ出ていた。U0 の 2.1.333 で easel が無かったこと (#287 の組み込みのプラグインの一覧の違い) と合わせ、版の違いではなく、サーバー側の断続的な配信 (rollout) とみなした。

所有者の決定 (2026-12-04): 抽出は、init の `plugins` の名前の集合が組み込みの一覧と同じか、その一覧に `cc-plugin-easel` を1つだけ足した集合のときに通す。どの場合も、すべてのプラグインが path `builtin`・source `<名前>@builtin` であることを求める。ほかのプラグインの追加・組み込みの一覧の欠け・builtin でない source の easel は、今までどおり測定を止める (exit 2)。どちらの形だったかは、試行ごとの `.meta.md` の「プラグイン (init)」の行に残る。
