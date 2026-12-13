# テスト観点: superpowers 類似プラグインの比較調査 (issue #390)

- 対象: issue #390 (本文はプラグイン名の一覧のみ)。持ち主の判断 (2026-12-13): 成果物は比較調査の文書1本 (`docs/superpowers/specs/`)、導入先は aidd プラグイン。コード・`plugin.json`・README・CHANGELOG は変えない
- 変更は文書のみで実行するコードが無いため、観点は「文書に対する確認」として書く。自動テストを足すものは無い

## 1. 正常系

| # | 観点 | 優先度 |
|---|---|---|
| N1 | issue 本文の一覧の全項目 (Spec Kit / BMAD / OpenSpec、GSD / Context Mode は別々に数える) が、文書に1項目ずつ載っている | must |
| N2 | 各項目に、公式の出典 (リポジトリ・公式ページの URL) と、superpowers・Claude Code の組み込み機能・aidd のどれと被るかの判定がある | must |
| N3 | 部分導入の候補と見送りの判定が、README「運用ルール」の重複禁止と、保守する面を減らす方針 (`docs/superpowers/specs/2026-12-13-slim-design-review-design.md` の「意図と理由」) に照らした理由つきで書かれている | must |
| N4 | 確かめられなかった事実は「未確認」と書かれ、推測で埋められていない | must |

## 2. 境界値

| # | 観点 | 優先度 |
|---|---|---|
| B1 | 公式リポジトリが見つからない・同名で複数ある項目 (例: GSD、ponytail) は、どれを指すと判断したかと根拠が書かれている | should |

## 3. 異常系

| # | 観点 | 優先度 |
|---|---|---|
| E1 | issue が示すブログ記事 (geekbye・zenn) の記述が公式リポジトリと食い違うときは、公式を採り、食い違いを書いている | should |

## 5. 回帰

| # | 観点 | 優先度 |
|---|---|---|
| R1 | 文書にローカルの絶対パス (`/Users/<名前>/`・一時ディレクトリ) が無い: `bash templates/check-local-paths.sh` が通る | must |
| R2 | 文書だけの追加で、既存の契約テスト4本と `claude plugin validate . --strict` が変わらず通る | should |

負荷・性能テストはスコープ外 (文書のみの変更のため不要)。
