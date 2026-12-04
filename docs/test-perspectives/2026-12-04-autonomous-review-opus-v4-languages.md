# テスト観点: autonomous-review の評価表に claude-opus-5-5 × Java・C#・C++・Go を足す (#315)

対象: `docs/superpowers/specs/2026-12-04-autonomous-review-opus-v4-languages-design.md`

変更の実体は `skills/autonomous-review/SKILL.md` の判定の文言 (モデルが読んで従う規則) で、実行されるコードは無い。テストは既存の契約テスト (`tests/autonomous-review-contract-test.sh`・`tests/command-contract-test.sh`) に、文言の有無と rubric との照合として足す。判定そのものを動かすテストは作れない (判定者はモデル)。

## 1. 正常系

| # | 観点 | 優先度 |
|---|---|---|
| N1 | 評価表に `claude-opus-5-5` の v4 の行があり、「評価した言語」が Java・C#・C++・Go、7種類 (`boundary`・`exception_handling`・`rename`・`refactor`・`input_validation`・`resource_handling`・`feature_extension`)、Claude Code 2.1.336、rubric 版 4、`tests/eval/results/2026-12-04-impl.md` を含む | must |
| N2 | v3 の行が残り、Python・TypeScript・JavaScript、7種類、2.1.332、rubric 版 3、`tests/eval/results/2026-11-30-impl.md` を含む (今の行の assert を新しい列の形に合わせる) | must |
| N3 | 「評価した言語」の文が、rubric の言語と拡張子の表から組み立てた7言語 (Python・TypeScript・JavaScript・Java・C#・C++・Go の順) の拡張子で「差分で変わったコードのファイルがすべて … で、少なくとも1つある」になっている (`tests/command-contract-test.sh` の照合) | must |
| N4 | `tests/eval/results/2026-12-04-impl.md` が存在する | must |
| N5 | `report.md` に言語ごとに当たった行の評価記録を書き、`residual_risks` に依った行ごとの項目を書く規則の文言がある | must |

## 2. 境界値 (ECP適用: 拡張子のクラス)

| # | 観点 | 優先度 |
|---|---|---|
| B1 | 範囲の外の例に `.php`・`.h`・`.cc`・`.cxx` があり、既存の `.jsx`・`.mjs`・`.cjs`・`.pyi`・`.mts` も残る | must |
| B2 | PHP が評価表にも「評価した言語」の文にも無い (`.php` が範囲の外であることの否定の assert) | must |
| B3 | 変更の種類の判定が「差分に出る言語の行の種類の共通部分」で、`other` を含めば満たさない文言が残る | should |

## 3. 異常系

| # | 観点 | 優先度 |
|---|---|---|
| E1 | `claude-fable-5-2`・`claude-sonnet-5-5` の行が無い (既存の否定の assert が残る) | カバー済み (`tests/autonomous-review-contract-test.sh` の sonnet・fable の否定) |
| E2 | rubric の表と SKILL.md の拡張子が食い違えば照合が失敗する | カバー済み (`tests/command-contract-test.sh` の照合。言語の列挙を広げるだけ) |

## 4. 状態遷移

該当なし (状態を持たない)。

## 5. 回帰

| # | 観点 | 優先度 |
|---|---|---|
| R1 | 表の後の段落に「コードのファイルが Python・TypeScript・JavaScript だけのとき」の旧文言が残らない (否定の assert) | must |
| R2 | v3 の根拠と残存リスクの文 (天井・10組の「明示」・codex の refactor-control) は残る | カバー済み (既存の assert) |
| R3 | v4 の残存リスクの注記: 天井効果、組ごとに欠陥ありケース1件 × 3試行、「明示」だけの11組、言語の混在が未測定、`CMakeLists.txt`、`cc-plugin-easel` の揺れ、PHP の契約違反 | must |
| R4 | `state.json` の `schema_version` は 9 のまま (既存の assert) | カバー済み |
| R5 | 評価表が設計書 (`2026-11-28-autonomous-review-independence-design.md`) に写されていない | カバー済み (既存の否定の assert) |
| R6 | `opus_row` を1行と仮定した既存の assert が、2行になっても意図どおり (行ごとに) 確かめる | must |

## 6. フレームワーク結合

該当なし。

負荷・性能テストはスコープ外 (この変更は文言だけ)。
