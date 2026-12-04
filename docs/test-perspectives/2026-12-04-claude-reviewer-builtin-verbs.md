# テスト観点: --reviewer claude の組み込みプラグイン一覧に cc-plugin-verbs を足す (#287)

対象: `skills/autonomous-review/SKILL.md` の「新しい文脈の claude -p によるレビュー」ブロックの init `plugins` 検査。
完全一致の許可リスト (名前・`path: builtin`・`source: <名前>@builtin`) に、2.1.336 で `--safe-mode` でも読み込まれた
`cc-plugin-verbs` (スピナー語句の `ui.verbs` フックだけを登録する) を足す。「ほかの組み込みは通さない」決定は維持する。

テストの置き場所: `tests/autonomous-review-contract-test.sh` の fake claude (init の `plugins`)。

## 1. 正常系

| # | 観点 | 優先度 |
|---|---|---|
| N1 | 2.1.336 で実測した init の `plugins` (sec-default・agents-md・telemetry・privacy・plugin-authoring・verbs・easel、全て `path: builtin`・`source: <名前>@builtin`) を返すセッションで、ブロックが `claude review: ok` で終わる | must |
| N3 | 2.1.336 が init・`rate_limit_event`・result (と `thinking_tokens`) に付ける `written_at` があっても `claude review: ok` で終わる (実装中に実機で見つけ、#287 に含めると決めた) | must |
| N2 | 2.1.332 で実測した6つだけの一覧でも、従来どおり `claude review: ok` で終わる (fake の既定) | カバー済み (既存の ok ケース) |

## 2. 境界値 (ECP適用: 許可される名前 / されない名前、`path`・`source` の一致 / 不一致)

| # | 観点 | 優先度 |
|---|---|---|
| B1 | `cc-plugin-verbs` の名前でも `source` が `@builtin` でない (`@inline` など) なら止まる | should |
| B2 | `cc-plugin-verbs` の名前でも `path` が `builtin` でないなら止まる | could (B1 と同じ判定式で、汎用の `builtin-wrong-path` がある) |
| B3 | 一覧に無い組み込みの名前 (`cc-plugin-other`) は止まる | カバー済み (`builtin-unknown-name`) |
| B4 | 空の一覧は通る | could (既存の挙動、変更なし) |

## 3. 異常系

| # | 観点 | 優先度 |
|---|---|---|
| E1 | ホストが足したプラグイン (`@inline`)、`path` だけ builtin、`path` が文字列でない、`plugins` が無い場合は止まる | カバー済み (`host-plugin`・`builtin-path-only`・`builtin-nonstring-path`・`plugins`) |

## 5. 回帰

| # | 観点 | 優先度 |
|---|---|---|
| R1 | 本文の列挙と Python の `builtin` の集合が同じ7つを持つ (片方だけ直す食い違いを防ぐ) | should |
| R2 | 既存の autonomous-review 契約テスト全体が通る | must |

## 7. セキュリティ

許可リストは新しいセッションが読み込んでよいものの信頼境界の検査であるため出力する。

| # | 観点 | 優先度 |
|---|---|---|
| S1 | 追加は名前の完全一致に留まり、`path: builtin` の形だけで通す緩め方になっていない (B3 の `cc-plugin-other` が止まり続ける) | must (B3 の既存テストを実行して確かめる) |

負荷・性能テストはスコープ外 (必要なら別途計画する)。
