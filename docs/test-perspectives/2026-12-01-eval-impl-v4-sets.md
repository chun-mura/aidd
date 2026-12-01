# テスト観点: eval impl v4 U1 言語ごとのセットと rubric 版 4 (#278)

対象: `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の U1 の部分 (4章 案A、5章のセット・rubric 版 4・準備/凍結/費用/parse のブロック・提案の前の検査・契約テスト、6章の使い方と rubric 版 4 の規則、7章、8章の U1 の行)。`code-review` の方式 (U2) とケースの追加 (U3) は対象外。

検証の場所: `tests/command-contract-test.sh` の eval impl の節 (ブロックを偽のリポジトリで実際に動かす既存の形を、セット単位に直して使う)。

## 1. 正常系

| # | 観点 | 優先度 |
|---|---|---|
| N1 | 既存31ケースが `tests/eval/impl/sets/{python,typescript,javascript,shared}/{cases,keys}/` にあり、各ケースのファイルのバイト列が移動前と同じ (`git mv` だけで中身を変えていない) | must |
| N2 | `shared` は validation-control (Python)・range-control (TypeScript)・js-format-control (JavaScript) の3件だけで、残る6件の対照は各言語のセットにある | must |
| N3 | 凍結のブロックが `<set>` を受け取り、`sets/<set>/freeze.sha256` を作る (そのセットの cases・keys と rubric・methods・固定プロンプト・準備のブロックのハッシュを含む) | must |
| N4 | 準備のブロックが `<set>` と `shared` のケースを、それぞれのセットの凍結と照らして準備し、I6 の保存先が `<run-id>/<set>/<case>/` になる | must |
| N5 | `--method <記録名>[,...]` で選んだ方式だけを準備・見積もる。省くと methods.md の全行 | must |
| N6 | parse と spend が、試行名の方式の部分を methods.md の記録名の一覧 (長いものから順) で読む | must |
| N7 | 提案の前の検査が、同じ `<eval-root>` に測ったセットと `shared` の run があり、`shared` の記録名の集合が測った方式を含むときだけ候補を出す (`# eval impl proposal-check:`) | must |
| N8 | rubric 版 4 が、候補の規則 (セットの対照 + 同じ結果ファイルの `shared` の対照)・記録名の単位で効く規則の範囲・言語と拡張子の対応表を持ち、v3 の 53〜61行の規則を置き換えている | must |

## 2. 境界値

| # | 観点 | 優先度 |
|---|---|---|
| B1 | `<set>` を省く・`shared` を指定する・`shared` のケース名だけを指定すると止まって測るセットを聞く (全セットを測らない) [ECP適用] | must |
| B2 | キーのファイルが0件 (セットのディレクトリはあるが keys が空) なら、準備と抽出が止まる (今は黙って何もハッシュしない) | must |
| B3 | 試行名の方式の部分の照合で、短い記録名が長い記録名の接頭辞になる場合も、長いものとして読む (例: `<case>-claude-opus-5-5-t1` が別の記録名に誤って読まれない) [ECP適用] | should |
| B4 | ケース名が全セットを通して一意 (同じ名前が2つのセットにあれば契約テストが落ちる) | must |
| B5 | 危険な変更 (認可) のケースは全セットを通して数えて1件以上 (`python` の1件) | should |

## 3. 異常系

| # | 観点 | 優先度 |
|---|---|---|
| E1 | 知らない記録名を `--method` に渡すと止まる | must |
| E2 | methods.md に方式の列が `同種`・`異種`・`既製品` 以外の行がある、または試行名が記録名に当たらないとき、parse と spend が exit 1 で止まる (今の parse は知らない行を読み飛ばす) | must |
| E3 | セットの凍結が無い・一致しない・未コミットのとき、`<set>` と `shared` のそれぞれで準備が止まる | must |
| E4 | `shared` の run が一部のケースだけ・`raw/freeze.sha256` が今の `sets/shared/freeze.sha256` と一致しないときに I2 が止まる。一致するときは準備を飛ばしたと表示する | must |
| E5 | 同じ `<eval-root>` で、`<eval-root>/methods` と違う `--method` を使うと止まり、別の `<eval-root>` を案内する | must |
| E6 | 提案の前の検査で、`shared` を別の `<eval-root>` で測った・方式がそろっていないとき、そのセットの候補を出さず理由を書く | must |
| E7 | キーの「言語:」がセットのディレクトリと一致しないと契約テストが落ちる | must |
| E8 | キーの混入の検査 (I2 の forbidden と抽出の部分文字列の一覧) が、自分のセット以外のセットの keys の文字列も拾う | must |

## 4. 状態遷移

| # | 観点 | 優先度 |
|---|---|---|
| S1 | v3 の `tests/eval/impl/freeze.sha256` が消え、新しい凍結は作られていない (凍結は U4 でまとめて作る) | must |
| S2 | `shared` は1つの `<eval-root>` で1回だけ準備され、2つ目のセットはその結果を使う (方式の集合は最初の `--method` で固定) | should |

## 5. 回帰

| # | 観点 | 優先度 |
|---|---|---|
| R1 | 既存の契約テストが守っていた性質 (凍結のブロックがシンボリックリンクを拒否・上書きしない・未コミットで止まる、準備がブリーフの漏れ・キーの写しで止まる、parse の JSON の契約、codex 抽出のスナップショット外の読み取りの検出) が、セット単位にしたあとも同じテストで確かめられている | must |
| R2 | 契約テストのケースの検査 (シードが変更の足す行にある、種類と言語の組) が、`sets/` の下の全ケースに対して動く | must |
| R3 | 古いパス (`tests/eval/impl/cases`・`tests/eval/impl/keys`・`tests/eval/impl/freeze.sha256`) を参照する箇所が、SKILL.md・rubric・methods・契約テスト・ほかのスクリプトに残っていない (`grep -rn` で確かめる) | must |
| R4 | skill の `argument-hint` を変えたので `python3 scripts/generate-asset-index.py --check` が通る | must |
| R5 | 契約テスト19本・`claude plugin validate . --strict`・shellcheck・`check-local-paths.sh` が通る | must |
| R6 | README の索引・CHANGELOG・plugin.json ×3 の版が同じ値で上がっている (運用ルール3) | must |

## 6. フレームワーク結合

| # | 観点 | 優先度 |
|---|---|---|
| F1 | ブロックは SKILL.md から目印で切り出して、偽のリポジトリで mock なしに実際に動かす (既存の `impl_block` の形) | must |

負荷・性能テストはスコープ外 (必要なら別途計画する)。
