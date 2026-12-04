# テスト観点: autonomous-review の `--max-budget-usd 2` の費用測定 (#309)

対象: issue #309。成果物は `tests/eval/results/2026-12-04-review-budget.md` と、それを作る使い捨ての測定スクリプト (コミットしない)。`skills/autonomous-review/SKILL.md` の値とプロンプトは変えない。

| ID | 分類 | 観点 | 優先度 |
|---|---|---|---|
| N1 | 正常系 | 測定のスクリプトが、SKILL.md の `# claude review:` ブロックを書き換えずに取り出し、置き換え記号 (`<snapshot>`・`<rundir>`・`<round>`・`<workdir>`) だけを差し替えて実行する (取り出したブロックの `--max-budget-usd 2` を含む引数が SKILL.md と一致する) | must |
| N2 | 正常系 | 試行ごとに init の `model`・`claude_code_version`、最後の result の `subtype`・`total_cost_usd`・`modelUsage` のモデル名を記録する。記録の値は stream の result から読む (ブロックの `-check.txt` だけに頼らない: 予算切れでは書かれない) | must |
| N3 | 正常系 | 既存の eval impl の記録 (2026-11-29・11-30・12-04-impl.md) から Opus 5.5 の同種試行の費用を取り出し、件数・中央値・最大値・2 USD 以上の件数が報告の表と合う (12-04 の opus の合計 27.2878 USD と一致する) | must |
| B1 | 境界値 [BVA適用] | 予算切れの判定: result の `subtype` が `error_max_budget_usd` の試行を「上限で止まった」に数える。`success` で `total_cost_usd` が 2 未満の試行は数えない | must |
| B2 | 境界値 [BVA適用] | 合計の上限: 次の試行を起動する前に、使った額 + 1試行の上限 (2 USD) が 9 USD (10 USD の9割) を超えるなら起動しない | must |
| E1 | 異常系 | ブロックが1で終わった試行 (起動の失敗・検査の失敗) を、費用が取れなくても試行の一覧から落とさず、理由つきで失敗として記録する。費用の無い失敗は上限の計算で 2 USD を使ったものとして数える | must |
| E2 | 異常系 | 実際の run と違う条件 (差分の大きさ、プロンプトの懸念点の書き手、キャッシュ) を結果ファイルに書く。eval impl の代理の分布は `--safe-mode`・`--restricted` が無く利用者の環境を読み込んだ条件であることを書く | must |
| S1 | 状態遷移 | 試行ごとに新しいスナップショット・実行IDディレクトリ・作業ディレクトリを作る (ブロックは既存の出力ファイルがあると起動しない) | should |
| R1 | 回帰 | `skills/autonomous-review/SKILL.md` とその契約テストを変えない (`git diff` に SKILL.md が出ない) | must |
| P1 | パス | 結果ファイルにローカルの絶対パスが入らない (`templates/check-local-paths.sh` が通る) | must |

フレームワーク結合: 該当なし (ライブラリのオーバーライドを持たない)。
セキュリティ: 結果ファイルは費用と件数だけを持ち、プロンプトやファイルの中身を保存しない (stream の本文は scratchpad に置き、コミットしない)。信頼境界の変更は無いので分類は出さない。

負荷・性能テストはスコープ外 (必要なら別途計画する)。
