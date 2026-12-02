# テスト観点: `/code-review` の出力を JSON の契約に変換する `scripts/code-review-findings.py` (#279)

対象: `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` 6章「変換器」。受け入れる形の根拠は `tests/eval/results/2026-12-01-code-review-probe.md` の「出力の形 (P6)」、出力は `skills/autonomous-review/SKILL.md` の JSON の契約 (`verdict`・`findings[]`)。

呼び出し: `python3 -I scripts/code-review-findings.py --repo <top> < <最終回答> > <JSON>`。終了コードは 0 (変換した)・1 (受け入れない。stderr に `code-review-findings: reject: ` の1行)・それ以外の非0 (変換器自身の失敗)。

## 1. 正常系

| # | 観点 | 優先度 |
|---|---|---|
| N1 | 実測の「指摘が複数」の出力 (散文 + 見出し + 番号付きの項目 + `Failure scenario:`) を、項目の数・`id` (`CR1`…)・`severity`/`source_severity`・`file`・`line`・`title`・`claim`・`evidence` に正しく変換する | must |
| N2 | 深刻度の読み替え: `Important`→`major`/`important`、`Pre-existing`→`minor`/`pre_existing`、`Nit`→`nit`/`nit` | must |
| N3 | `verdict` は `important` が1件以上なら `changes_requested`、Pre-existing・Nit だけなら `approved` | must |
| N4 | 実測の「指摘0件」の出力 (番号付きの項目が無く、`Code review found no issues.` の1行がある) を `{"verdict": "approved", "findings": []}` にする | must |
| N5 | 行の範囲 `path:10-12` は `line` に 10 を入れる [BVA適用] | must |
| N6 | 項目の中の入れ子の箇条書き・番号は本文 (`claim`) として扱い、別の項目にしない | must |
| N7 | 項目のパスが作業コピーの絶対パスでも、`file` はリポジトリからの相対パスになる (実測で絶対パスが出た) | must |
| N8 | `title` は本文の最初の文、`evidence` は `Failure scenario:` の本文 (無ければ空文字列)、`verification` は空文字列 | should |
| N9 | 出力は JSON の契約のキーの集合と型どおり (`line` は整数) | must |

## 2. 境界値

| # | 観点 | 優先度 |
|---|---|---|
| B1 | 指摘1件 (見出しが `1 finding:`) | should |
| B2 | `path:line` の行が0や負、範囲が逆順 (`12-10`) は受け入れない [BVA適用] | should |

## 3. 異常系 (exit 1 と `code-review-findings: reject: ` の1行)

| # | 観点 | 優先度 |
|---|---|---|
| E1 | 空の入力・空白だけ | must |
| E2 | 散文だけ (項目が無く、指摘0件の行も無い) | must |
| E3 | エラーの文 (予算切れ・失敗の報告など、項目も0件の行も無いもの) | must |
| E4 | 知らない深刻度 (`Blocker` など) の項目 | must |
| E5 | `path:line` の無い番号付きの項目 | must |
| E6 | パスがリポジトリの外を指す (`../x`、外の絶対パス、シンボリックリンクで外へ出るもの) | must |
| E7 | 項目の外に、読めない番号付きの行がある (散文の中の `1. ...` の箇条書き) | must |
| E8 | 番号付きの項目と、指摘0件の行が両方ある (どちらの形とも決められない) | should |
| E9 | 拒否の stderr は1行だけで接頭辞が付き、stdout には何も書かない | must |
| E10 | `--repo` が無い・存在しないディレクトリなどの使い方の誤りは、1 以外の非0で終わる (変換器自身の失敗と「受け入れない」を区別できる) | must |

## 4. 状態遷移

該当なし (stdin から読んで stdout に書くだけで、状態を持たない)。

## 5. 回帰

| # | 観点 | 優先度 |
|---|---|---|
| R1 | 新しいテストを CI の matrix と `.claude/CLAUDE.md` のテストの一覧・本数に足し、既存の19本と `check-local-paths.sh`・shellcheck が通る | must |
| R2 | テストに使う実測の出力に、ローカルの絶対パスを残さない (置き換えの印にする) | must |

## 6. フレームワーク結合

| # | 観点 | 優先度 |
|---|---|---|
| F1 | スクリプトを `python3 -I` で実際に起動し、stdin・stdout・終了コードで確かめる (関数を直接呼ぶだけにしない) | must |

負荷・性能テストはスコープ外 (必要なら別途計画する)。
