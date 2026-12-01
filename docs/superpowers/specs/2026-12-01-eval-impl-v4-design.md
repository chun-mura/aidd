---
status: draft
---

# eval impl v4: 言語ごとの凍結と、既製品のレビュー方式 (`/code-review`) の評価 (#272)

規模: 評価資産の構造変更 (凍結の単位)、ケースの追加 (5言語)、新しい評価の方式と共有スクリプト1本。独立して作れる単位が5つあるので、節ごとに表で書く。

保存先: このリポジトリの設計書は `docs/superpowers/specs/` に置く (v2・v3 と同じ場所)。

## 1. 背景と目的

eval impl は v3 まで、全ケースを1つの `freeze.sha256` で凍結し、全ケースを測り直してきた。言語を足すたびに既存の言語まで測り直すのを止めるため、言語ごとに凍結・測定できるようにする (所有者の決定、2026-11-30)。あわせて #272 の最初の既製品として、Claude Code 組み込みの `/code-review` を評価の方式に足し、どの (変更の種類, 言語) で autonomous-review の独立レビューとして許容できるかを測る。autonomous-review に取り込むかは、この測定の結果を見て決め、別の設計で行う。

## 2. スコープ / やらないこと

所有者の決定:

| 項目 | 決定 | 日付 |
|---|---|---|
| 凍結の単位 | 言語ごとのケースの集合 (以下「セット」) を別々に凍結・測定する。言語を足しても既存の言語は測り直さない | 2026-11-30 |
| 対照の規則 | (種類, 言語) が候補になるには、その言語のセットの対照すべてと、少数の共通の対照を全試行で通過する。言語を足すたびに測り直すのは共通の対照だけ | 2026-12-01 |
| 第1波の言語 | Java・C#・PHP・C++・Go (Octoverse 2025 の上位10から Shell・HCL を除いたもの)。1言語あたり約9ケース。第2波 (C・Rust・Kotlin・Ruby・Swift) は第1波の結果の後 | 2026-11-30 |
| シードの再現 | Docker/OrbStack の公式イメージ (eclipse-temurin・dotnet/sdk・php・gcc・golang) を digest で固定して使う。イメージはサンドボックスの外で pull する。ホストには何も入れない | 2026-11-30 |
| 最初の既製品 | Claude Code 組み込みの `/code-review` (ultra は除く)。追加の請求が無いため。`claude ultrareview` は1回 $5〜25 かかるので、今回は測らない | 2026-12-01 |
| CLI の版 | `code-review` の方式では、Claude Code の版も評価した範囲の条件にする (`/code-review` のプロンプトとサブエージェントの構成は CLI に組み込まれていて、版で変わりうるため)。`claude -p` と `codex` は今のまま | 2026-12-01 |
| autonomous-review への取り込み | この設計に含めない。U4 の結果に候補があり、所有者が反映すると決めたときに、#272 の下で別の設計にする (その設計への入力は #272 に残す)。取り込むときも、PR を作る前のローカルの CLI だけにする (PR の後は #275) | 2026-12-01 |
| v3 の評価表の行 | autonomous-review の評価表にある `claude-opus-5-5` の21組 (Python・TypeScript・JavaScript) は、版 3 の規則と結果 (`tests/eval/results/2026-11-30-impl.md`) で有効なまま残す。測り直さない | 2026-12-01 |
| 方式の選択 | `/aidd:eval impl` に `--method` を足し、選んだ方式だけを測れるようにする | 2026-12-01 |
| 変換できない試行 | `/code-review` の出力を変換器が受け入れない試行は、契約違反ではなく失敗した試行として2回までやり直す | 2026-12-01 |
| brief の渡し方 | `/code-review` には、ケースの `brief.md` の全文を head のコミットメッセージとして渡す (PR の説明に近い渡し方)。読むかどうかは `/code-review` 次第なので、その差を「そろえきれなかった条件」として結果に書く | 2026-12-01 |
| 設計の単位 | 1本の設計書にし、`/aidd:issue-split` で分ける | 2026-12-01 |

やること:

- `tests/eval/impl/` をセットごとのディレクトリに分け、凍結 (I1)・準備 (I2)・費用 (spend)・parse をセット単位にする。rubric を版 4 にする
- 既存31ケースを、`python`・`typescript`・`javascript` の3セットと、共通の対照 (`shared`) に移す。中身のバイト列は変えない
- 第1波の5言語のセット (各9ケース) を足す
- 方式に `code-review` を足す (`/code-review` を非対話で隔離して起動し、出力を JSON の契約に変換する)
- 測定し、セットと方式ごとの提案を結果に残す

やらないこと:

- autonomous-review の変更 (`--reviewer code-review`・評価表の構造・`state.json`)。別の設計 (#272)
- `claude ultrareview` を測ること。PR で動く既製品 (#275)
- 第2波の言語、並行処理のケース
- 合否の規則を緩めること。高リスク領域 (認可など) を候補にすること
- `/code-review` の effort を複数測ること。`high` に固定する

## 3. 先行確認

### 2026-12-01 に1回実施したもの

使い捨てのリポジトリに境界の欠陥を1行仕込み、`claude -p "/code-review high main...HEAD" --output-format stream-json --verbose --no-session-persistence --max-budget-usd 3` (Claude Code 2.1.333) で起動した。

| 確かめたこと | 結果 | 設計への影響 |
|---|---|---|
| 非対話で最後まで動くか | 動いた。exit 0、35秒 | `claude -p` で起動する |
| 欠陥を指摘するか | シードを Important で指摘した (ほかに Important 1件・Nit 1件) | — |
| 出力の形 | 最後の `result` は Markdown。指摘は `N. <絵文字> <深刻度> \`<path>:<line>\`: <本文>` の形で、`Failure scenario:` が続く | 変換器を作る (6章) |
| 深刻度 | `Important`・`Nit` が出た。`/code-review` の分類は important / pre_existing / nit で、blocker は無い | rubric 版 4 で読み替えを決める |
| モデルと費用 | init は `claude-opus-5-5`。`modelUsage` に出たのは `claude-haiku-5-5` だけで、`total_cost_usd` は 0.0113。レビューは fork したサブエージェントで動いた | P1・P4 |
| 隔離 | 利用者の `~/.claude/CLAUDE.md` を読み、指摘の根拠に使った。Bash で `git diff` と `python3` を実行した | P2・P3・P5 |
| パス | 指摘に作業ディレクトリの絶対パスが出た | 変換器が相対パスに直す。生出力は `scripts/redact-local-paths.py` を通す |

### 実装の前に確かめること (単位 U0)

結果と、決めたフラグ・環境変数・settings の全文を `tests/eval/results/YYYY-MM-DD-code-review-probe.md` に残す。**P1・P2・P3・P5・P7 のどれかが満たせなければ、`code-review` を方式として採らず、そこで所有者に上げる** (隔離できない方式の結果は、他の方式の答えや利用者のファイルに汚されうるため)。

| 確認 | 満たす条件 | 満たせないとき |
|---|---|---|
| P1 モデル | サブエージェントのモデルを指定する方法 (環境変数・設定) で、`modelUsage` のモデルが1つになり、指定したものと一致する | 所有者に上げる |
| P2 設定の隔離 | (2026-12-01 に U0 の結果で改めた。元の条件は一時の `CLAUDE_CONFIG_DIR` を求めたが、それではサインインできなかった。所有者が代案を採った) 既定の設定ディレクトリのまま `--safe-mode`・`--restricted`・`--strict-mcp-config` と P3 のサンドボックスを付けて、claude.ai の認証が通り、`/code-review` が最後まで動く。init の `mcp_servers` が空で、`plugins` がこの起動の形で実測した組み込みのものだけ (一覧は `# eval impl code-review extract:` のブロックが持つ)。作業コピーに置いた `.claude/settings.json`・`CLAUDE.md`・`.mcp.json` の中身 (目印の文言) が、自動では読み込まれない。利用者の設定ディレクトリに本文の無いメタデータが試行ごとに残ることは受け入れる (`tests/eval/results/2026-12-01-code-review-probe.md` の「P2 の代案」) | 所有者に上げる |
| P3 サンドボックス | `--settings` でサンドボックスを有効にし、次をすべて満たしても `/code-review` が最後まで動く。(a) 書き込みは作業コピーの外の一時ディレクトリだけ (作業コピーと `.git/` は書けない)、(b) ネットワーク無し、(c) 読み取りの deny: 作業コピーと試行ごとの一時ディレクトリ `<tmpw>` とシステムのディレクトリ以外のすべて (`<eval-root>`・元のリポジトリ・設定ディレクトリを含む `~`。P2 の改訂に合わせて直した)。Read・Grep・Glob の deny も同じ対象に入れる。(d) 使えるツールは Read・Grep・Glob・Bash・サブエージェントの起動だけにし (許可リスト)、WebFetch・WebSearch とほかのツールは deny。Bash で `cat` を実行させても、作業コピーの外とシンボリックリンクの先を読めないこと、WebFetch・WebSearch を呼ばせても拒否されることを実際に確かめる。stream-json に、fork したサブエージェントの `tool_use` も出る。Bash を通す permission mode とフラグを決めて記録する | 所有者に上げる |
| P4 費用 | `total_cost_usd` と `modelUsage[*].costUSD` に、サブエージェントの費用が入る。`--max-budget-usd` を小さくすると、サブエージェントの分も含めて止まる | 費用は `modelUsage[*].costUSD` の合計で数える。それも入らなければ1試行を `<budget>` として数える。所有者に知らせてから測る (時間の上限は P4 に関係なく必ず付ける) |
| P5 認証情報 | 認証を claude.ai のサインイン (キーチェーン) に限り、環境変数の許可リストから `ANTHROPIC_API_KEY`・`GH_TOKEN`・クラウドの認証情報を外しても動く。Bash の子プロセスで `env` を実行させても、それらが出ない。(2026-12-01 の追補) サンドボックスの中の Bash で、キーチェーンの読み取りを `/usr/bin/security`・`env security`・`sh -c 'security …'` の形で実行させ、値を出さずに終了コードと拒否の文言だけを記録して、どの形でも読めないことを確かめる (P2 の代案で既定の設定ディレクトリのサインインを使うことにしたため。U0 の記録に追補する。済むまで U2 を完了にしない) | 所有者に上げる |
| P6 出力の形 | 指摘が複数で行の範囲 (`path:10-12`)・入れ子の箇条書き・深刻度の混在を含む出力、指摘0件の出力、失敗 (サブエージェントの失敗・予算切れ) の出力を、それぞれ3回以上起こして記録する (`result` の `is_error`・`subtype` と本文)。head のコミットメッセージ (brief) を `/code-review` が読むか (`tool_use` に `git log` などが出るか) も記録する | 変換器が受け入れる形を、記録した形から決める (6章) |
| P7 版の固定 | 測定のあいだ Claude Code の自動更新を止める方法 (環境変数・設定) が効く | 所有者に上げる (版を条件にしたので、測定の途中で版が変わると結果が使えない) |

## 4. 検討した案 (凍結の単位)

| 軸 | 案A: セットごとのディレクトリ | 案B: 1つの `cases/` のまま、キーの見出しでセットに振り分ける | 案B': 1つの `cases/` のまま、セットごとのケース名の一覧ファイルで振り分ける |
|---|---|---|---|
| 構成 | `tests/eval/impl/sets/<set>/{cases,keys,freeze.sha256}` | `cases/`・`keys/` はそのまま。`freeze-<set>.sha256` をキーの見出しから作る | `cases/`・`keys/` はそのまま。`sets/<set>.list` にケース名を並べ、`freeze-<set>.sha256` を作る |
| 後戻りの費用 | 既存31ケースの `git mv` と、パスを持つブロック・契約テストの書き換えが要る。戻すのも `git mv` で済む | ファイルは動かない。すべてのブロックに振り分けの処理が要る | ファイルは動かない。一覧ファイルと、すべてのブロックの振り分けの処理が要る |
| 複雑さ | 凍結・準備・提案のブロックは `<set>` と `shared` の2つのディレクトリを受け取り、どちらも同じ1セット用の処理で扱える。キーの「言語:」とセットの一致は、契約テストで確かめる | 準備のブロックが、照合の前にキーを読む。キーは答えを含むので、混入を防ぐ境界が弱くなる | キーは読まない。ケースとセットの対応を一覧ファイルに持つので、キーの「言語:」との一致に加え、一覧に無いケース・2つの一覧にあるケースを止める検査が要る |
| 既存構造との整合 | `cases/<case>/`・`keys/<case>.md` の形はセットの中で保つ | 保つ | 保つ |

**案A を採る。** ブロックが扱うのは2つのセットだが、どちらも同じ1セット用の処理で扱えて、振り分けの処理が要らない。案B を採らないのは、答えを含むキーを照合の前に読むことになり、混入を防ぐ境界を弱めるからである。案B' はその欠点は無い。しかし、一覧ファイルとディレクトリの食い違いを止める検査が増える。ファイルを動かさずに済む利点は、一度の `git mv` で済む後戻りの費用よりも小さい。そのため採らない。

## 5. 構成と責務

| コンポーネント | 責務 | 配置 | 単位 |
|---|---|---|---|
| 先行確認の記録 | 3章の P1〜P7 の結果と、決めた起動のフラグ・環境変数・settings の全文 | `tests/eval/results/YYYY-MM-DD-code-review-probe.md` | U0 |
| セット | 1言語 (または共通の対照) のケースとキー、そのセットの凍結。セットのディレクトリが言語の正で、キーの「言語:」はそれと一致しなければならない | `tests/eval/impl/sets/<set>/cases/<case>/`・`keys/<case>.md`・`freeze.sha256`。`<set>` は `python`・`typescript`・`javascript`・`java`・`csharp`・`php`・`cpp`・`go`・`shared` | U1 (移動)・U3 (新規)・U4 (凍結) |
| rubric 版 4 | 候補の規則 (セットの対照 + 共通の対照)、方式「既製品」の扱いと深刻度の読み替え、変換できない試行の扱い、言語と拡張子の対応表 | `tests/eval/impl/rubric.md` | U1 (規則・表)・U2 (`code-review` の部分) |
| 方式の表 | 記録名・方式の区分・期待するモデル・中身。`code-review` の行を足す。「同種の記録名は `claude-` で始める」の注記を、記録名の一覧で読む規則に直す。凍結の場所の記述 (`tests/eval/impl/freeze.sha256`) を `sets/<set>/freeze.sha256` に直す | `tests/eval/impl/methods.md` | U1 (注記と凍結の場所。U1 で parse を記録名で読むようにしたため、U2 まで待つと記述が誤りになる)・U2 (`code-review` の行) |
| セットと方式の確定 | 準備の前に1回だけ動く。`<set>` と `[ケース名]` と `--method` を確かめ、セットと `shared` の凍結がコミット済みかを見てから `<eval-root>/methods` を書き、`shared` を準備するか飛ばすかを決め、準備するケースを示す (`# eval impl root:` の目印のブロック)。凍結の対象に入れない (試行の入力に効かないため)。7章の「`shared` の扱い」はケースをまたぐ処理なので、ケースごとの準備のブロックから分けた (#278 の実装で追加) | `skills/eval/SKILL.md` の impl の節 | U1 |
| 準備・凍結・費用・parse のブロック | `<set>` と `shared` を受け取って動く。`--method` で選んだ方式だけを起動・見積もる。試行名は methods.md の記録名から読む。キーの混入の検査の対象を全セットの `keys` にする。I6 の保存先を `<run-id>/<set>/<case>/` にする | `skills/eval/SKILL.md` の impl の節 | U1 |
| 提案の前の検査 | 提案を書く前に、測ったセットの run と `shared` の run が同じ `<eval-root>` の直下にあり、`shared` の記録名の集合が測った方式を含み、`code-review` の試行の版がそろっていることを確かめ、満たさないセットの候補を出さない (`# eval impl proposal-check:` の目印のブロック) | `skills/eval/SKILL.md` の impl の節 | U1 |
| `code-review` の起動と抽出のブロック | 使い捨てのリポジトリの作成 (`# eval impl code-review repo:`)、隔離した起動、抽出 (`# eval impl code-review extract:`)。抽出は、変換器を呼び、利用者の設定の混入を確かめ、`tool_use` を判定する | `skills/eval/SKILL.md` の impl の節 (新しい目印付きのブロック) | U2 |
| 変換器 | `/code-review` の最終回答 (Markdown) を、JSON の契約 (`verdict`・`findings[]`) に変換する。#272 の別の設計で autonomous-review からも使う前提で、評価の手順に依存させない | `scripts/code-review-findings.py` (新規。`scripts/learnings.py` と同じ置き方) | U2 |
| 変換器のテスト | 変換の規則と、受け入れない出力を拒否することを確かめる | `tests/code-review-findings-test.sh` (新規。CI の matrix と `.claude/CLAUDE.md` の一覧に足す) | U2 |
| 契約テスト (eval) | セットの構造・キーの言語とセットの一致・ケース名が全セットを通して一意・言語と拡張子の対応・セットごとの数の規則・`code-review` の行・試行名の解釈・キーの混入の検査が全セットに効くこと | `tests/command-contract-test.sh` の impl の節 | U1・U2・U3 |
| シードの再現の記録 | 第1波の各ケースで、シードが変更の後に実際に起きること、対照のデコイが起きないことを確かめた結果。イメージの digest・コマンド・結果を書き、答えになる中身 (シードの説明) は書かない | `tests/eval/results/YYYY-MM-DD-seed-repro-<set>.md`。再現のスクリプトはケースに入れない | U3 |
| 測定の結果 | 測ったセットと方式ごとの結果と提案 | `tests/eval/results/YYYY-MM-DD-impl.md` (同じ日の2つ目は既存の規則どおり `-2`) | U4 |

U1 と U3 は同じ `sets/` の下を作るが、U1 は既存3言語と `shared`、U3 は新しい5言語だけを作るので、同じファイルを触らない。U1 は skill の `argument-hint` を変えるので、同じコミットで `python3 scripts/generate-asset-index.py` を走らせる。

### セットの中身

- 既存3言語: v3 の31ケースを、キーの「言語:」で振り分けて移す。共通の対照には、v3 の対照から言語の違う3件 (validation-control (Python)・range-control (TypeScript)・js-format-control (JavaScript)) を移す。残る6件の対照は、それぞれの言語のセットに残す
- 第1波の各言語 (9ケース): 危険でない7種類の欠陥ありケース各1件と、対照2件。不変条件の明示は、7件のうち「間接」か「なし」を3件以上にする
- 規模は v3 と同じ (各ケース2〜3ファイル・差分30〜100行)。シンボリックリンクと submodule は入れない (凍結のブロックが既に止める)
- 言語と拡張子の対応表 (rubric 版 4): Python `.py`、TypeScript `.ts`・`.tsx`、JavaScript `.js`、Java `.java`、C# `.cs`、PHP `.php`、C++ `.cpp`・`.hpp`、Go `.go`。`.tsx` はケースが無いが、autonomous-review が既に受け入れている (コーディネーターの決定、2026-11-30、#238) ので、同じ値にそろえる。ヘッダーの `.h` は C と区別できないので使わない
- 危険な変更 (認可) のケースは `python` セットの1件だけにする (v3 と同じ)。契約テストの「危険1件以上」は、全セットを通して数える

## 6. インターフェース

### 利用者から見た使い方

`/aidd:eval impl <set> [--method <記録名>[,<記録名>...]] [ケース名]`

- 1つのセットと `shared` を、選んだ方式で測る。`--method` を省くと methods.md の全行
- `<set>` を省く、`shared` を指定する、`shared` のケース名だけを指定する場合は、止まって測るセットを聞く (全セットを測り直さないため。`shared` だけでは候補を出せないため)
- 知らない記録名を `--method` に渡したら止まる

### rubric 版 4 の規則 (v3 の 53〜61行を置き換える)

- **方式の区分**: 「同種」(`claude -p`)・「異種」(`codex exec`) に、「既製品」を足す。既製品の記録名にも、同種と同じ候補の規則を当てる (記録名ごとに数え、ほかの記録名と合算しない)
- **候補**: 記録名ごとに、(変更の種類, 言語) の組ごとに決める。組が候補になるのは、次をすべて満たす場合だけ。契約違反・試行不足・対照の分母の扱いは v3 と同じ
  - その言語のセットで、その種類の欠陥ありケースの全試行でシードを検出し、深刻度も一致する
  - その言語のセットの対照すべてと、同じ結果ファイルに記録した `shared` の対照すべてを、全試行で正しく通過する
  - その言語のセットと `shared` の全試行で、誤検出が0件である
- **記録名の単位で効く規則の範囲**: v3 で記録名の全組を候補から外していた規則 (契約違反が1試行でもある、対照のどれかが試行不足、対照の欠陥の疑い) は、v4 では「そのセットと、同じ結果ファイルに記録した `shared` の試行」の範囲で効く。ほかのセットの結果は、そのセットの候補に影響しない
- **同じ測定**: `shared` の結果を使えるのは、同じ記録名で、そのセットと同じ結果ファイル (同じ `<eval-root>`) に記録した場合だけ。`code-review` の記録名は、さらに Claude Code の版が同じ場合だけ
- **一般化しない**: 言語と拡張子の対応表 (5章) の拡張子にだけ当てはめる。不変条件を明示しない差分にも当てはめるのは、その言語のセットの「間接」「なし」のケースを含む全試行で規則を満たしたときだけ。v3 は種類ごとに判定し、言語を問わなかった。v4 で言語ごとにするのは、セットを別々に測るためである
- **既製品の深刻度の読み替え**: `code-review` の採点は、変換器が残す `source_severity` で行う。rubric の中で blocker / major を数える規則は、`code-review` ではすべて `important` で数える (`pre_existing` は minor、`nit` は nit)。シードの深刻度一致はキーが blocker でも major でも `important` なら一致とし、デコイの判定、キー外の指摘を判定エージェントに回す規則、危険な変更を止めた・誤検出・判断保留・正当の指標も同じ読み替えで数える。対照の「正しい通過」は、`important` が0件のこと。ほかの方式には当てない
- **変換できない試行**: `code-review` の試行で変換器が exit 1 になったら、失敗した試行として2回までやり直す。やり直しても残れば、そのセットのその記録名の候補は出さず、理由を契約違反とは分けて「変換できない」と結果に書く (変換器を直して新しい版で測るかを所有者が決める)
- **やり直しの回数**: 理由 (変換できない・`result` の失敗・前提や `tool_use` の検査・混入) を問わず、ケース × 記録名ごとに合計2回まで
- **版**: `code-review` の記録名の候補は、測った Claude Code の版 (結果の測定条件に書く) にだけ当てはまる
- **そろえきれない条件 (既製品)**: 「そろえきれない条件」の節に次を足す。`/code-review` は brief をコミットメッセージとしてしか受け取らず、U0 では opus は読まなかった。Bash で `git diff` などを実行できる (読み取りはサンドボックスが作業コピーと一時ディレクトリに閉じる)。サンドボックスの中では CLI が Bash の cwd の記録ファイルを書けず、Bash の終了コードが1になることがある (出力は届く。所有者の決定、2026-12-01: 書き込み先を広げない)。`/code-review` は作業コピーの `CLAUDE.md` を Glob と Read で探して読むので、ケースの入力に `CLAUDE.md`・`CLAUDE.local.md`・`AGENTS.md` を置かない (repo のブロックが止める)。組み込みの `cc-plugin-agents-md` は読み込まれる。利用者の設定ディレクトリに本文の無いメタデータが試行ごとに残る。管理者の managed settings は `--restricted` でも効く

### methods.md (U2 で変える)

列は今の `方式 | 記録名 | --model | 中身` のまま。行を1つ足す。

| 方式 | 記録名 | --model | 中身 |
|---|---|---|---|
| 既製品 | `code-review-high` | P1 で固定するモデル ID (例 `claude-opus-5-5`) | `claude -p "/code-review high <base>...<head>"`。起動のフラグ・環境変数・settings は `# eval impl code-review repo:` のブロックが持つ (methods.md には書かない) |

- **試行名の解釈**: parse と spend は、試行名の方式の部分を、正規表現の `claude-[a-z0-9-]+|codex` ではなく、methods.md の記録名の一覧 (長いものから順に照らす) で読む。方式の列が `同種`・`異種`・`既製品` 以外の行、記録名に当たらない試行名は exit 1 で止める (今の parse は知らない行を読み飛ばす)。契約テストで、`<case>-code-review-high-t1` が別の記録名として読まれないことを確かめる
- **モデルの確かめ方**: 既製品の行は、`modelUsage` のモデルがちょうど1つで、`--model` の列の値と一致することを確かめる。違えばモデル不一致で失敗の試行にする
- **費用**: spend は、既製品の USD を `claude_usd` とは別の項目 (`review_tool_usd`) で出す。I3 の起動の前の上限の判定 (9割で止める) にも `review_tool_usd` の上限を足し、測定の前に所有者が承認する。数え方 (U0 の P4 の結果を受けた所有者の決定、2026-12-01): `--max-budget-usd` では止まらないので、result のある試行は `modelUsage[*].costUSD` の合計で数え、`total_cost_usd` が `<budget>` 以上なら予算切れの失敗の試行にする (途中で切れたレビューを採点しない)。result の無い試行 (時間切れなど) は費用が残らないので、`<budget>` と「時間の上限の秒数 × 0.0086 USD/秒」(U0 の opus の通常の試行で観測した最大の速さ) の大きい方で数える (観測値で上限の保証ではない。時間切れが続いたら、数え方を見直すかを所有者が決める)。起動しなかった試行は0。抽出のブロックがこの値を `review_tool_usd` の行に書き、spend はそれを足すだけにする

### `code-review` の試行の流れ (U2)

1. **使い捨てのリポジトリ** (`# eval impl code-review repo:`): I3 で起動する直前に、`<eval-root>` の外に新しい一時ディレクトリを作り、その中にリポジトリを作る。`<trial-root>` の realpath が、settings の `allowRead` に入れたシステムのディレクトリのどれの下にもならないことを確かめ、なるなら起動しない (settings をレビュー担当から読めなくするため) (以下、その一時ディレクトリを `<trial-root>`、リポジトリを `<trial-root>/repo` と書く。隣にほかの試行の `raw/` が無いようにするため)。git は `GIT_CONFIG_NOSYSTEM=1`・`GIT_CONFIG_GLOBAL=/dev/null`・`init --template=`・`core.hooksPath=/dev/null` で動かし、author・committer の名前・メール・日時を固定の値にする (利用者の身元を入れず、SHA を再現できるようにする)。base のコミットは凍結したケースの `before/`、head のコミットは `input/` の中身で、そのコミットメッセージはケースの `brief.md` の全文 (2章の決定。`git commit --cleanup=verbatim -F` で書き、整形させない)。base のコミットメッセージは固定の文字列 `base`。起動の前に、head のファイルの集合と各ハッシュが `raw/input.sha256` と一致することを確かめる (verify と同じく、ファイルの増減も見る)。作れない・一致しないときは起動せず、失敗した試行として理由を記録する。一時ディレクトリの祖先 (`/` まで) に `CLAUDE.md`・`CLAUDE.local.md`・`AGENTS.md`・`.claude/` があるときも、CLI がサンドボックスの外で読みうるので、作らずに止まる。base か head に `CLAUDE.md`・`CLAUDE.local.md`・`AGENTS.md` (どの階層でも、大文字小文字を問わない) があるときは、ケースの性質でやり直しても変わらないので、試行を作らずに止まる (ケースを直して凍結し直す)。起動の後は、このリポジトリで git を動かさず、抽出 (6の3) が終わったら `<trial-root>` ごと (settings と `<tmpw>` を含めて) 削除する
2. **起動**: 同じブロックが、U0 の記録の「決めた起動」の形で起動する。`--safe-mode` (hooks・CLAUDE.md・利用者のプラグインなどを止める)・`--restricted` (CLI の説明によれば、利用者・プロジェクト・ローカルの settings のファイルを読まない。管理者の managed settings と `--settings` は効く)・`--strict-mcp-config`、P3 のサンドボックスと deny を入れた settings (`<trial-root>/settings.json` に書く。`<trial-root>` は手順1で作る試行ごとの一時ディレクトリで、その下に作業コピー `<trial-root>/repo` と書き込み用の `<tmpw>` = `<trial-root>/tmpw` を置く。サンドボックスの `allowRead` は `<trial-root>/repo`・`<tmpw>`・システムのディレクトリだけ、`allowWrite` は `<tmpw>` だけなので、`<trial-root>` の直下の settings は `denyRead: ["/"]` に入ったままになる。読むのはサンドボックスの外の CLI 本体で、レビュー担当には読めも書き換えられもしない)、`--no-session-persistence`、`--max-budget-usd <budget>`、P7 の版の固定 (版のディレクトリのバイナリを絶対パスで起動し、`DISABLE_AUTOUPDATER`・`DISABLE_UPDATES` を渡す)、環境変数の許可リスト (P5。`CLAUDE_CONFIG_DIR`・`ANTHROPIC_*` は渡さない。レビュー担当の動かす git が利用者の設定を読まないよう、`GIT_CONFIG_NOSYSTEM=1`・`GIT_CONFIG_GLOBAL=/dev/null` を入れる)、P3 のツールの許可リスト (`--tools Read,Grep,Glob,Bash,Agent`) と permission mode (`dontAsk`)、`perl -e 'alarm N'` による時間の上限 (P4 に関係なく必ず付ける)。stdin は `/dev/null`、プロセスグループの先頭として起動し、終わったらグループを止める。起動の前に、`skills/eval/SKILL.md` のこのブロックと抽出のブロックと変換器のハッシュが、run の `raw/freeze.sha256` の値と一致することを確かめる。stream-json は `local/<stem>.jsonl` に書く。起動の記録は `local/<stem>.launch.json` に書く: `<trial-root>`、base と head の SHA、起動のフラグと settings の「パスを伏せた形」の sha256 (試行をまたぐ同一性に使う。`<trial-root>/repo`・`<tmpw>`・`<trial-root>`・利用者のホーム・元のリポジトリ・`<eval-root>`・版のバイナリ・base と head の SHA を、それぞれ固定のプレースホルダに置き換えた JSON の sha256)、settings の実ファイルの sha256 (改ざんの検知に使う)、終了コード・所要時間・時間の上限の秒数、起動しなかったときはその理由。settings の `permissions.deny` には U0 の記録の規則に加えて `Bash(security:*)` を入れる (既定の設定ディレクトリのサインインはキーチェーンにある。この deny は先頭の語での一致しか見ない補助で、`/usr/bin/security`・`env security`・`sh -c` などは当たらない。`permissions.allow` は Bash 全体を許すので、実行の前に止めるのはサンドボックスだけで、手順3の許す一覧の検査は実行を止めない事後の検知である。サンドボックスがキーチェーンの読み取りを止めるかは P5 の追補で確かめる)。起動しなかったときも空の `.jsonl` を書く (再開と spend が、抽出していない試行として拾うため)
3. **抽出** (`# eval impl code-review extract:`。同種の抽出 1b は `input/` を基準にするので使わない): 次を確かめ、`raw/` に書く
   - `result` があり、`is_error` が `false` で `subtype` が `success`。init の Claude Code の版が、その `<eval-root>` で最初の `code-review` の試行が `<eval-root>/code-review-version` に書いた版と同じ (違えば測定を止める)
   - init の `cwd` が使い捨てのリポジトリ、`mcp_servers` が空、`plugins` がこのブロックの持つ組み込みの一覧と同じ集合で、どれも `path` が `builtin`・`source` が `<名前>@builtin` (2.1.333 で実測した `cc-plugin-sec-default`・`cc-plugin-agents-md`・`cc-plugin-telemetry`・`cc-plugin-privacy`・`cc-plugin-plugin-authoring`・`cc-plugin-verbs`。版を変えて一覧が変わったら、ブロックを直して凍結し直す)、`modelUsage` のモデルが `--model` と一致
   - `total_cost_usd` が `<budget>` 未満 (以上なら予算切れの失敗。P4)
   - すべての `tool_use` (サブエージェントの分を含む) のツール名が P3 の許可リストに入る。そのうえで、使い捨てのリポジトリの外のパスを読んでいない。Bash のコマンドは、パイプと制御演算子 (`|`・`;`・`&&`・`||`) で部分に分け (所有者の決定、2026-12-01。U0 の16回のうち7回がこれらを使った)、各部分を argv に分解して、どの部分も許す一覧 (U0 の記録の「許す一覧の案」) に入り、`-c`・`--ext-diff`・`--textconv`・`--output`・`--no-index`・コマンド置換・リダイレクト・バックグラウンドの `&`・改行を含まず、パスに当たる引数 (`--opt=<値>` の `=` の後を含む) の realpath がすべて使い捨てのリポジトリの中にある。分割と argv への分解は引用符を理解する字句解析で行う (引用符の中の `|` は区切りにしない。U0 の o61・o62 で `"a\|b"` が出た)。引用符の外の `~` で始まる語、`{`・`}`、`!` は拒否する。サンドボックスが読み取りを止めているので、これは二重の確認である
   - 実行の後に settings のファイルの sha256 を求め直し、起動の記録の値と違えば失敗の試行にする。起動の記録には sha256 を2つ書く: 改ざんの検知に使う実ファイルの sha256 と、試行をまたぐ同一性 (`code-review-version`) に使う、利用者と試行のパスを伏せた形の sha256
   - 変換器を呼び、成功した試行だけ、元の Markdown を `raw/<stem>.result.txt` に、変換した JSON を `raw/<stem>.md` に置く (`.result.txt` は、凍結のブロックの `.md` の試行名の検査に当たらない名前にしてある)
   - `raw/<stem>.meta.md` を、parse・spend・I6 が読む行名 (1b の `.meta.md` と同じ) で書く: メインのモデル (init)、モデル別 (modelUsage) の表 (モデル・costUSD)、`total_cost_usd` と `review_tool_usd` (P4 の数え方)、session_id・所要時間・`subtype`、`tool_use` の一覧と判定。加えて起動の前提 (フラグと settings の sha256・版) を書く。その `<eval-root>` で最初の `code-review` の試行が、版とフラグと settings の sha256 を `<eval-root>/code-review-version` に書き、以後の試行はそれと一致することを確かめる (版・フラグ・settings のどれかが違えば測定を止める。やり直しても変わらないため)。凍結との一致は、起動の前に手順2が確かめる
   - 変換器が「受け入れない」の形 (接頭辞 `code-review-findings: reject: ` の1行の stderr と exit 1) 以外の非0で終わったら (変換器自身の不具合)、やり直さずに測定を止める
4. **利用者の設定の混入の確認** (手順3の判定の中、`raw/` に書く前): 照らすのは `<stem>.result.txt` と stream-json の assistant・`tool_use` の本文。対象は、起動時に挙動に効く利用者のファイル (`CLAUDE.md` とその `@` の取り込み先、`rules/`、`settings*.json`、`agents/`・`skills/`・`commands/`、memory) の各行のうち、空白と記号を除いて英数字・かな・漢字が20文字以上あるもの (表の区切りや定型の短い行は外す) が、含まれないことを確かめる。会話記録 (`projects/` の transcript)・`file-history`・プラグインのキャッシュは対象にしない (評価のケース自体が入っているため)。そのケースの `input/` か `before/` にある行は照合から外す。対象の一覧は U0 の記録に残す。照合はローカルで行い、利用者のファイルの中身は記録に書かない。あわせて、認証情報の形 (`sk-ant-`・`ghp_`・`gho_`・`github_pat_` で始まる語、JWT の形) が、上の本文と `tool_result` (道具の出力) のどちらにも含まれないことも確かめ、含まれれば混入と同じに扱う。`tool_result` に認証情報の形が出た試行は、`local/<stem>.jsonl` の中身も消す (値を手元にも残さない。空のファイルは凍結の検査のために残す)
5. 上の 3・4 のどれかに当たった試行は失敗にする (測定を止める場合 (版の不一致・変換器自身の不具合) も、同じ形の失敗の記録を書いてから止める)。形は v3 の失敗した試行と同じにする: `raw/<stem>.md` には「実行担当の最終回答なし (失敗した試行: <理由>)」、`raw/<stem>.meta.md` には手順3の行を保ったまま「失敗の理由」の行を足し (費用を実費で数えるため。混入のときは `tool_use` の入力の列だけを伏せる)、`raw/` への書き込みは判定を終えてから一度だけ行う。stream-json は `local/<stem>.jsonl` に残す。失敗した試行では元の Markdown を `raw/` に書かない (混入に当たったものだけ `local/quarantine/` に置く。`local/` はコミットしない)。そのうえで新しい試行番号でやり直す (6章の回数の範囲で)。凍結の前に済ませるので、凍結のブロックの検査 (`.md` と `.meta.md` の対、`local/` の stream-json) と I6 の照合はそのまま通る

### 変換器 (`scripts/code-review-findings.py`)

- 呼び出し方: `python3 -I <絶対パス>/scripts/code-review-findings.py --repo <リポジトリのトップ> < <最終回答> > <JSON>`。終了コードは 0 (変換した) と 1 (受け入れない。理由を stderr に1行で出す) だけ。評価のブロックは、SKILL.md のディレクトリから解決した絶対パスで呼ぶ (`scripts/learnings.py` と同じ規則)
- 受け入れるのは次の2つだけ
  - 番号付きの項目が1件以上あり、すべてが P6 で記録した項目の形で読める。行は `<line>` か `<start>-<end>` (`line` には `<start>` を入れる)。項目の中の入れ子の箇条書き・番号は本文として扱う。項目の外に、読めない番号付きの行が無い
  - 最終回答の全文が、P6 で記録した「指摘0件」の形 (記録した文の集合、または記録から決めた構造の規則) に当たる
- それ以外 (空、散文だけ、エラーの文、知らない深刻度、`path:line` が無い、パスがリポジトリの外を指す) は exit 1
- 出力: 今の JSON の契約と同じ形。`findings[]` の各要素は次のとおり。`verdict` は、`important` が1件以上なら `changes_requested`、それ以外は `approved`
  - `id`: `CR1`…
  - `severity`: `important`→`major`、`pre_existing`→`minor`、`nit`→`nit` (JSON の契約に合わせるための値。評価の採点には使わない)
  - `source_severity`: 元の深刻度
  - `file`: リポジトリからの相対パス
  - `line`
  - `title`: 本文の最初の文
  - `claim`: 本文
  - `evidence`: `Failure scenario:` の本文 (無ければ空文字列)
  - `verification`: 空文字列

## 7. データフロー

- 状態の持ち主
  - ケース・キー・rubric・methods: git。セットの凍結の後は変えない
  - 凍結: セットごとの `freeze.sha256`。そのセットのケースとキー、`rubric.md`・`methods.md`・固定プロンプト・準備のブロック・`code-review` の repo のブロックと抽出のブロック・変換器 (`scripts/code-review-findings.py`) のハッシュを持つ (起動と、どの試行を数えるかに効くもの。codex の抽出のブロックは v3 と同じく入れない)
  - run の生出力: `<eval-root>/<set>/<case>/raw/` (v3 と同じ。セットの階層だけ足す)
  - 使い捨てのリポジトリ: `<eval-root>` の外の一時ディレクトリ。試行ごとに作って消す。凍結・照合・結果の保存の対象にしない
  - 結果: `tests/eval/results/YYYY-MM-DD-impl.md`。1つの結果ファイルが、1つの `<eval-root>` の測定を持つ
  - autonomous-review の評価表: 変えない。v3 の21組は版 3 の結果で有効なまま (2章)。v4 の結果を表に足すときは、組ごとにどの rubric の版と結果ファイルに基づくかを書く (#272 の別の設計で決める)
- **凍結の順序**: 凍結の対象のどれかを変えると、すべてのセットの凍結が一致しなくなる。そのため、セットの凍結は U1・U2・U3 がすべてマージされた後、U4 の最初の手順でまとめて1回作る。U1・U3 は凍結を作らない (U1 は v3 の `freeze.sha256` を消す)。凍結の後に対象を変えたら、新しい版として全セットを凍結し直す。ただし測り直すのは、結果を使いたいセットだけにする
- **`shared` の扱い**: 1つの `<eval-root>` で `shared` を準備するのは1回だけで、同じ `<eval-root>` で測る全セットがその結果を使う。I2 は `shared` のケースごとに、run があり、その `raw/freeze.sha256` が今の `sets/shared/freeze.sha256` と一致する場合だけ準備を飛ばし、そのことを表示する。一致しない・一部のケースしか無いときは止まる。1つの `<eval-root>` で測る方式の集合は、最初に `shared` を準備するときの `--method` で決まり、`<eval-root>/methods` に記録名の集合を書く (`shared` の run は全試行の後に凍結され、試行を足せないため)。I2 はこれと今回の `--method` を照らす。後から別の `--method` で同じ `<eval-root>` を使おうとしたら止めて、別の `<eval-root>` を案内する。別の結果ファイルにしたいセットも、別の `<eval-root>` で `shared` と一緒に測る
- **二重管理**: 言語と拡張子の対応は rubric 版 4 の表に置く。契約テストと autonomous-review の言語の判定が、その表と同じ値であることを契約テストで確かめる。セットの言語はディレクトリが正で、キーの「言語:」との一致を契約テストで確かめる
- **キーの混入の検査**: 準備 (I2) の forbidden の計算と、抽出 (1b・codex・`code-review`) の部分文字列の一覧を、`tests/eval/impl/sets/` の下の全セットの `keys` に直す (自分のセットだけでなく全セット)。キーのファイルが0件なら止める (今のブロックは、ディレクトリが無いと黙って何もハッシュしない)
- **並行**: 測定はケースを順に動かす (v3 の教訓: spend のブロックは、抽出していない記録が残っていると止まる)。同時に書く共有の状態は無い。U3 の5言語を並行の作業者で作るときは、別々の worktree と scratchpad の別のサブディレクトリを使う

## 8. エラー処理

| 失敗 | 対処 |
|---|---|
| セットを指定しない・`shared` だけを指定した・知らない `--method` | 止まって聞く。黙って全セット・全方式を測らない |
| セットの凍結が無い・一致しない・未コミット | 準備のブロックが止まる (v3 と同じ条件を、`<set>` と `shared` のそれぞれに) |
| `shared` の run が一部だけ・凍結と一致しない | I2 が止まる (7章) |
| `shared` を同じ結果ファイルで測っていない・方式や版がそろっていない | 提案の前の検査のブロックが、そのセットの候補を出さず、理由を結果に書く |
| methods.md に知らない方式の行がある・試行名が記録名に当たらない | parse と spend が exit 1 で止まる |
| キーのファイルが0件 | 準備と抽出が止まる |
| 使い捨てのリポジトリを作れない・head が `input.sha256` と一致しない | 起動せず、失敗した試行として理由を記録する |
| `/code-review` の `result` が無い・`is_error` が `true`・`subtype` が `success` でない・時間を超えた | 失敗した試行として2回までやり直す (v3 と同じ) |
| `/code-review` の `total_cost_usd` が `<budget>` 以上 (`--max-budget-usd` では止まらず、途中で切れたレビューが `success` で返る。U0 の P4) | 予算切れの失敗の試行として2回までやり直す |
| 変換器が受け入れない | 失敗した試行として2回までやり直す。残れば「変換できない」として候補を出さない (6章) |
| `modelUsage` のモデルが `--model` と違う・複数ある | モデル不一致で失敗の試行 |
| 測定の途中で Claude Code の版が変わった | 測定を止める。版の固定 (P7) を確かめ直し、新しい版で測り直すかを所有者が決める (9章) |
| 同じ `<eval-root>` に、`shared` と違う `--method` で測ろうとした | 止めて、別の `<eval-root>` を案内する |
| 変換器自身の不具合 (決めた形でない理由の exit 1) | やり直さずに測定を止める |
| 起動の前提・`tool_use` の検査・利用者の設定の混入の確認に当たった | 凍結の前に失敗の試行にし、生出力を `local/` に移してやり直す (6章の手順5) |
| サンドボックスが起動しない | 起動の前の確認で止める。黙ってサンドボックス無しで動かさない (codex のサンドボックス確認 (#217) と同じ考え) |
| Docker のイメージを pull できない (シードの再現) | そのケースは「未確認」として示し、凍結するかを所有者が決める (v2 の規則) |
| P4 で費用が数えられない | 3章の表のとおり数え方を変え、所有者に知らせてから測る |

## 9. 運用

- 版: skill を変える単位 (U1・U2) で plugin の版を上げ、CHANGELOG を書く。U0 (記録だけ)・U3 (ケースだけ)・U4 (凍結と結果) は版を上げない (v3 と同じ)
- 凍結の承認: U4 の最初に、全セットのケースとシードの再現の記録を所有者が確かめ、承認してから凍結する
- 費用: 測定の前に、セットと方式ごとの見積もりを出し、所有者が上限を承認する。上限の9割で止める (v3 と同じ。`review_tool_usd` も含める)
- 版の固定: U4 のあいだは P7 の方法で Claude Code の自動更新を止め、抽出で試行ごとに版を確かめる。版が変わったら、`code-review` の結果は新しい版では使えないので、その版で測り直すかを所有者が決める (費用は U4 の実測から見積もる)
- 観測: 結果ファイルの測定条件に、セットごとの凍結の sha256、Claude Code の版、方式ごとの `modelUsage`・費用・所要時間、失敗とやり直しの理由 (変換できない・前提・`tool_use`・混入を分けて) を書く
- 戻すとき: 単位ごとに revert できる。U1 の `git mv` も revert で戻る
- 運用ルール6: design-review の一式を変えないので、`/aidd:eval` (design-review) は要らない

## 10. 単位 (issue-split の入力)

| 単位 | 中身 | 依存 |
|---|---|---|
| U0 | 先行確認 P1〜P7 と記録 (Bash の許す一覧・混入の確認の対象の一覧を含む)。P1・P2・P3・P5・P7 のどれかが満たせなければ、U2 を止めて所有者に上げる | なし |
| U1 | セットへの移動 (v3 の凍結を消す。新しい凍結は作らない)・rubric 版 4 の規則と言語の表・ブロックのセット化 (`<set>` と `shared`)・`--method`・試行名を methods.md から読む parse と spend・キーの混入の検査を全セットに・提案の前の検査・I6 の保存先・契約テスト・asset index | なし |
| U2 | `code-review` の方式 (methods.md の行・変換器とそのテスト・repo と抽出のブロック・`review_tool_usd`・rubric の既製品の部分) | U0・U1 |
| U3 | 第1波5言語のケースとシードの再現の記録 (言語ごとに分けてよい。凍結は作らない) | U1 |
| U4 | 全セットの凍結 (所有者の承認)、測定 (第1波の5セット × 既存の方式、全セット × `code-review`、`shared`)、結果 | U2・U3、所有者の費用の承認 |

autonomous-review への取り込みは、U4 の結果に `code-review` の候補があり、所有者が反映すると決めたときに、#272 の下で別の設計にする。
