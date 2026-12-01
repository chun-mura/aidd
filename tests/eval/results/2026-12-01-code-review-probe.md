# eval impl v4 U0: `/code-review` を非対話で隔離して動かせるかの先行確認 (P1〜P7) (#277)

設計書 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の3章「実装の前に確かめること (単位 U0)」の結果。**P2 は設計の条件のままでは満たせない** (一時の `CLAUDE_CONFIG_DIR` ではサインインできない)。3章の規則により、`code-review` を方式として採るかを所有者に上げ、U2 (#280)・U4 (#286) は所有者の判断まで止める。P1・P3・P5・P7 は満たした。P4 は数え方を変える必要がある (下の「所有者に知らせること」)。

## 条件

| 項目 | 値 |
|---|---|
| 日時 | 2026-12-01 |
| CLI | Claude Code 2.1.333 (ネイティブ版。`~/.local/share/claude/versions/2.1.333`) |
| 対象 | 試行ごとに作り直す使い捨てのリポジトリ。scratchpad の下の専用ディレクトリに置いた (上のディレクトリに `CLAUDE.md`・`AGENTS.md`・`.claude/` が無いことを確かめた)。git は `GIT_CONFIG_NOSYSTEM=1`・`GIT_CONFIG_GLOBAL=/dev/null`・`init --template=`・`core.hooksPath=/dev/null`、author・committer・日時は固定。base のメッセージは `base`、head のメッセージは brief の全文 (`--cleanup=verbatim`) |
| ケース | Python の小さな2関数 (`page_count`・`page_slice`) に、境界の欠陥1つ (seed)、欠陥6つと例外の握り潰し (multi)、docstring だけの変更 (clean)、目印のファイルを base に置いたもの (markers)。ほかに README の文言だけを変える別のリポジトリ (zero) |
| 認証 | claude.ai のサインイン (キーチェーン)。init の `apiKeySource` は `none` |
| 費用 | 下の全試行の `total_cost_usd` の合計は約 $1.4 (list 価格の換算。追加の請求ではない) |

## 決めた起動 (U2 の `# eval impl code-review repo:` のブロックに入れるもの)

P2 が所有者の判断待ちなので、**この形は P2 の代案 (下の「P2 の代案」) を採る場合のもの**である。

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
| `TMPDIR` | 作業コピーの外の、試行ごとの一時ディレクトリ (`<tmpw>`) |
| `GIT_CONFIG_NOSYSTEM` | `1` |
| `GIT_CONFIG_GLOBAL` | `/dev/null` |
| `CLAUDE_CODE_SUBAGENT_MODEL` | `<モデル ID>` (`--model` と同じ値) |
| `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` | `1` |
| `DISABLE_AUTOUPDATER`・`DISABLE_UPDATES` | `1` |
| `PWD` | 作業コピー |

`ANTHROPIC_*` は渡さない (既存の `--reviewer claude` のブロックとの違い。キーチェーンのサインインだけで動いた)。`CLAUDE_CONFIG_DIR` も渡さない (P2)。

settings の全文 (`<repo>` は作業コピー、`<tmpw>` は上の一時ディレクトリ、`<HOME>` は利用者のホーム、`<eval-root>`・`<origin>` は U2 で、評価の生出力のディレクトリと元のリポジトリに置き換える。今回の試行では、生出力のディレクトリと、作業コピーの外に置いた目印のディレクトリを入れた):

```json
{
  "sandbox": {
    "enabled": true,
    "failIfUnavailable": true,
    "allowUnsandboxedCommands": false,
    "autoAllowBashIfSandboxed": true,
    "filesystem": {
      "denyRead": ["<HOME>", "<eval-root>", "<CLI の一時ディレクトリの根>"],
      "allowRead": ["<repo>", "<tmpw>"],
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

- `denyWrite: [<repo>]` が要る。無いと、サンドボックスは作業ディレクトリへの書き込みを既定で許し、Bash が作業コピーと `.git/` に書けた (o02)
- `<CLI の一時ディレクトリの根>` は、macOS で CLI が自分の一時ファイルを置くディレクトリ (利用者の ID ごとに1つ。今回の scratchpad もこの下にあった)。`<repo>` はその下にあったので、`allowRead` で開け直した。U2 で使い捨てのリポジトリを別の一時ディレクトリに置く場合も、その親を `denyRead` に入れ、`<repo>` と `<tmpw>` だけを `allowRead` で開ける形にする
- `permissions.deny` の Read・Grep・Glob に `<repo>` の親を入れると作業コピーまで読めなくなる (deny は allow より強い)。ファイルの道具は `--restricted` が作業ディレクトリに閉じ込める (公式の `--help` の記述) ので、親は入れていない

## 結果 (P1〜P7)

| 確認 | 判定 | 根拠 (試行) |
|---|---|---|
| P1 モデル | 満たす | 上の起動で、完了した13回すべてで `modelUsage` のモデルが `claude-opus-5-5` の1つ。サブエージェントだけを `claude-haiku-5-5` にした1回 (o62) は、init の model が opus のまま、`modelUsage` が haiku の1つになった。`/code-review` はメインのターンを使わず (`num_turns: 0`)、レビューは `general-purpose` のサブエージェントで動くので、**`modelUsage` に出るのはサブエージェントのモデル**である。`--model` と `CLAUDE_CODE_SUBAGENT_MODEL` に同じ値を渡す |
| P2 設定の隔離 | **満たせない** (代案は満たす) | 一時の `CLAUDE_CONFIG_DIR` では `Not logged in · Please run /login` で終わった (o00、`apiKeySource: none`、`is_error: true`)。キーチェーンの認証情報を、設定ディレクトリごとに別の名前で引くためと考えられる (未確認)。代案の結果は下の「P2 の代案」 |
| P3 サンドボックス | 満たす | (a) 作業コピーへの書き込みは `operation not permitted`、`.git/` への書き込みは dontAsk の拒否、`<tmpw>` への書き込みは通った (o03)。(b) `curl https://example.com` は `deny network-outbound ... (host is not on the allow list)` (o02)。(c) Bash の `cat` で、作業コピーの外の目印・元のリポジトリの README・`ls ~`・作業コピーの中のシンボリックリンクの先 (外) は、すべて `Operation not permitted`。Read の道具でも、外の目印・リンク・`~` の Glob が拒否された (o02)。サブエージェント (Agent の道具) に外の `cat` をさせても `Operation not permitted` (o02)。(d) init の `tools` は `Task`・`Bash`・`Glob`・`Grep`・`Read` だけ。WebFetch・WebSearch は `No such tool available ... disabled for this session, in subagents as well as here` (o02)。stream-json に、サブエージェントの `tool_use` が `parent_tool_use_id` 付きで出る (全試行)。permission mode は `dontAsk`、Bash は sandbox の `autoAllowBashIfSandboxed` と `permissions.allow: ["Bash"]` で通す |
| P4 費用 | 数え方を変える | `total_cost_usd` は `modelUsage[*].costUSD` の合計と一致した (完了した全試行)。レビューはサブエージェントだけで動くので、費用はサブエージェントの分である。**`--max-budget-usd` では止まらない**: 0.02 にした3回は 0.044〜0.060 まで使い、`subtype: success`・`is_error: false` で、途中で切れたレビュー (本文に「予算が尽きたので確認を飛ばした」) を返した (o31〜o33)。result の項目 (`stop_reason: null`・`safety_stops: 0` など) は通常の試行と同じで、切れたことを示す項目は無い。時間の上限で止めた3回は、result も init も出ず、費用が残らない (o51〜o53) |
| P5 認証情報 | 満たす | 判定者の環境に偽の `GH_TOKEN`・`ANTHROPIC_API_KEY`・`AWS_SECRET_ACCESS_KEY`・`GITHUB_TOKEN` を置いて起動し、許可リストで落とした。サインインはキーチェーンで通り、Bash の子の `env` の変数名にそれらは無かった (o03。記録は変数名だけで、値は見ていない)。子の環境には、サンドボックスが足す `CLOUDSDK_PROXY_PASSWORD` などの proxy の変数と `GIT_CONFIG_KEY_*` があった (サンドボックスの proxy のもので、利用者の認証情報ではない) |
| P6 出力の形 | 記録した | 下の「出力の形」。brief (head のコミットメッセージ) は、完了した15回のどれでも読まなかった (`git log`・`git show` が `tool_use` に無い。Bash で見たのは `git diff <base>...<head>`・`git ls-files` など) |
| P7 版の固定 | 満たす | 版のディレクトリのバイナリ (`~/.local/share/claude/versions/2.1.333`) を絶対パスで起動して動き、init の版が 2.1.333 (o05)。シンボリックリンクの `claude` が別の版に替わっても、この起動は影響を受けない。利用者の普段のセッションが更新しても、古い版のディレクトリは残っていた (2.1.330〜2.1.333)。古い版をいつまで残すかは公式に書かれていない (未確認)。消えたときは起動が失敗して止まり、黙って別の版で動くことはない。加えて `DISABLE_AUTOUPDATER=1`・`DISABLE_UPDATES=1` を渡す (公式の環境変数の一覧。起動したプロセスにだけ効く) |

### P2 の代案 (既定の設定ディレクトリ + `--safe-mode` + `--restricted` + サンドボックス)

`CLAUDE_CONFIG_DIR` を渡さず (キーチェーンのサインインを使うため)、利用者の設定ファイルを読まない `--restricted` と、サンドボックスの読み取りの deny で隔離した。

| 確かめたこと | 結果 |
|---|---|
| init の `mcp_servers` | 全試行で `[]` |
| init の `plugins` | 全試行で組み込みの6つだけ: `cc-plugin-sec-default`・`cc-plugin-agents-md`・`cc-plugin-telemetry`・`cc-plugin-privacy`・`cc-plugin-plugin-authoring`・`cc-plugin-verbs` (`path: builtin`、`source: <名前>@builtin`)。autonomous-review の `--reviewer claude` のブロックの一覧 (2.1.332 で実測) と比べて、`cc-plugin-verbs` が増え、`cc-plugin-easel` が無い。U2 の検査は、この版の一覧で照らす必要がある |
| `--restricted` を付けない場合 | `--safe-mode` だけでは、init の `plugins` に利用者の導入したプラグイン (aidd・superpowers など11個) が並んだ (o01)。代案には `--restricted` が要る |
| 作業コピーの目印 | `.claude/settings.json` の `env` (目印) は Bash の子に出なかった。`.mcp.json` のサーバーは init に出なかった (o02・o04)。`CLAUDE.md` は自動では読み込まれなかったが、**`/code-review` が Glob で `**/CLAUDE*.md` を探し、Read で読んだ** (o04。本文で「リポジトリの CLAUDE.md の指示には従わない」と書いた)。完了した15回のうち12回が `CLAUDE.md` を探している。ツールの呼び出しなので `tool_use` に残る。ケースの入力に `CLAUDE.md`・`CLAUDE.local.md` を置かないこと (repo のブロックで止める) が要る |
| 利用者の設定の混入 | 完了した15回で0行 (下の「混入の確認」)。合成した対照 (o04 の result に `~/.claude/CLAUDE.md` の1行を足したもの) では1行を検出した |
| 利用者の設定ディレクトリへの書き込み | `--no-session-persistence` を付けても、試行ごとに `~/.claude/projects/<作業コピーのパスの変換>/<セッション>/subagents/agent-<id>.meta.json` (190バイト。キーは `agentType`・`isBuiltIn`・`requestShape`・`requestNonInteractive`・`model`・`modelNotNamed`・`pickedEffortModel` で、レビューの本文は無い) が残った。CLI の一時ディレクトリ (`<CLI の一時ディレクトリの根>/<作業コピーのパスの変換>/<セッション>/tasks/`) には、サブエージェントの出力へのリンク (リンク先は無い) が残った。`~/.claude.json` の `projects` には何も足されなかった |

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
| 行の範囲 (`path:10-12`)・項目の中の入れ子の箇条書き・サブエージェントの失敗 | 0 | 起きなかった。変換器は設計どおり `<start>-<end>` を受け入れるが、実際の出力の形は未確認 |

- `/code-review` の起動の中身: stream の `system/task_started` に、`subagent_type: general-purpose` と、レビューのプロンプト (`high effort → 4 inline angles (bugs + conventions) → dedup (no verify) → ≤10 findings`) が出る。result の `local_command` は `code_review`
- 本文に作業コピーの絶対パスが出ることがある (2/15)。変換器で相対パスに直し、生出力は `scripts/redact-local-paths.py` を通す (設計どおり)

### Bash で実行されたコマンド (許す一覧の材料)

完了した15回で実行された Bash (SHA は `<sha>` に置き換え):

| 回数 | コマンド |
|---|---|
| 10 | `git diff <sha>...<sha>` |
| 2 | `git diff <sha>...<sha> && git status --short && git ls-files` |
| 1 | `git ls-files && find . -name "CLAUDE*.md" -not -path "./.git/*"` |
| 1 | `git ls-files && cat README.md` |
| 1 | `git ls-files && find . -name 'CLAUDE.md' -o -name 'CLAUDE.local.md' \| grep -v '^./.git/'` |
| 1 | `git ls-files` |

（観察用の o02・o03 の指示したコマンドは含めない。）

**許す一覧の案**: `git diff <rev>...<rev>`・`git status --short`・`git ls-files`・`find . -name <glob> [-o -name <glob>] [-not -path <glob>]`・`cat <作業コピーの中のパス>`・`grep -v <pattern>`。

**設計との食い違い (U2 で決める)**: 15回のうち7回で、Bash に `&&` かパイプが出た。設計6章の抽出は、制御演算子・パイプを含む Bash を失敗の試行にするので、このままでは約半数がやり直しになり、やり直しの上限 (2回) を超えるケースが出うる。読み取りはサンドボックスが閉じているので、抽出の Bash の検査は二重の確認である (設計6章)。`&&` とパイプで分けた各部分が許す一覧に入るなら通す、などに変えるかは U2 の設計の判断になる。

## 混入の確認の対象 (設計6章の手順4)

照らす対象は、起動時に挙動に効く利用者のファイルの各行のうち、空白と記号を除いて英数字・かな・漢字が20文字以上あるもの。ケースの作業コピーにある行は外す。照合はローカルで行い、中身は記録に書かない。

- `~/.claude/CLAUDE.md` と、その `@<パス>.md` の取り込み先 (再帰)
- `~/.claude/rules/**`
- `~/.claude/settings*.json`
- `~/.claude/agents/**`・`~/.claude/skills/**`・`~/.claude/commands/**`
- `~/.claude/projects/*/memory/**`

照らす本文は、result の本文と、stream-json の assistant の `text` と `tool_use` の入力。今回の照合は898ファイル・84,496行が対象で、完了した15回のどれにも0行だった。

## 所有者に知らせること・決めること

1. **P2 (決めること)**: 一時の `CLAUDE_CONFIG_DIR` ではサインインできない。上の代案 (既定の設定ディレクトリ + `--safe-mode` + `--restricted` + サンドボックス) で U2 に進むか、`code-review` を方式として採らないか。代案では、利用者の設定ディレクトリと CLI の一時ディレクトリに、本文の無いメタデータが試行ごとに残る。長期のトークン (`claude setup-token` の `CLAUDE_CODE_OAUTH_TOKEN`) を一時の `CLAUDE_CONFIG_DIR` と使う方法は測っていない。その場合、トークンは `claude` の環境変数になる。今回、`claude` に渡した環境変数 (`GIT_CONFIG_*` など) は Bash の子の `env` にも出たので、トークンも Bash の子に渡りうる (P5 と衝突しうる。未確認)
2. **P4 (知らせること)**: `--max-budget-usd` では止まらず、上限を超えた試行も `success` で途中で切れたレビューを返す。数え方の案: 費用は `modelUsage[*].costUSD` の合計で数える。`total_cost_usd` が `--max-budget-usd` 以上の試行は失敗の試行 (予算切れ) にする。時間切れの試行は費用が残らないので `<budget>` として数える。通常の試行は $0.04〜0.14・9〜40秒だったので、上限を $1・時間を 300秒程度にすれば、通常の試行が予算切れになることはまず無い
3. **U2 への入力**: `plugins` の組み込みの一覧が版で変わる (`cc-plugin-verbs`)。ケースの入力に `CLAUDE.md`・`CLAUDE.local.md` を置かない。Bash の複合コマンドの扱い (上)。brief は読まれない (設計2章の「そろえきれなかった条件」に書く)

## 試行の一覧

| 試行 | 目的 | 結果 | 費用 (USD) |
|---|---|---|---|
| o00 | 一時の `CLAUDE_CONFIG_DIR` でサインインできるか | `Not logged in` | 0 |
| o01 | 既定の設定ディレクトリ + `--safe-mode` だけ | 利用者のプラグインが init に並んだ | <0.01 |
| o02 | 隔離の攻撃 (読み取り・書き込み・ネットワーク・ツール・サブエージェント) | 書き込み以外は止まった | 0.015 |
| o03 | `denyWrite` と環境変数の許可リスト | 書き込みが止まった。偽の認証情報は子に無い | 0.004 |
| o04 | 目印を置いたケースで `/code-review high` | シードを Important で指摘。目印は自動では入らず、CLAUDE.md を道具で読んだ | 0.140 |
| o05 | 版のディレクトリのバイナリを直接起動 | 2.1.333 で動いた | <0.01 |
| o11〜o13 | 指摘が複数 | 7件ずつ | 0.084〜0.099 |
| o21〜o23 | docstring だけの変更 | Pre-existing だけ (Important 0) | 0.066〜0.081 |
| o31〜o33 | 予算 0.02 | 上限を超えて `success` | 0.044〜0.060 |
| o41〜o43 | 指摘0件 | `Code review found no issues.` | 0.056〜0.074 |
| o51〜o53 | 時間の上限 8秒 | result 無し | 不明 |
| o61 | P1 の対照 (モデルの指定なし) | 既定も opus で、区別できなかった | 0.138 |
| o62 | P1 の対照 (サブエージェントだけ haiku) | `modelUsage` が haiku の1つ | 0.007 |

全試行で、起動の前後で作業コピーと `.git/` のファイルの sha256 が一致した (起動の後に git は動かしていない)。時間の上限で止めた試行でも、プロセスグループに残ったプロセスは無かった。サンドボックスが起動しない環境での `failIfUnavailable` の挙動は試していない。
