# 適合判定の報告の例 (使い捨ての repo での実証)

[判定の規則と流れ](../../docs/assurance/adoption.md) / 設定: [`qualification/qualification.json`](qualification/qualification.json) / 実行: [`tests/assurance/qualification-test.sh`](../../tests/assurance/qualification-test.sh)

**架空のサンプルである。保証の宣言ではない。** すべての証拠は fixture で、実際の VM・実際の CI・GitHub では取っていない。そのため、採用した主張はどれも `適合` にならない。

## 対象

| 項目 | 値 |
|---|---|
| 構成ID | `poc-orbstack-arm64` |
| 対象 | 試験が一時ディレクトリに作る使い捨ての git repo (remote なし) の1コミット (`target.source_sha`) と、そこから作った `app.tar.gz` (`target.artifact_digest`) |
| 開発の実行 | `agent:aidd-autopilot-runner` (架空) |
| 判定者 | `ci:example-org/assurance-policy verify job` (架空) |
| 承認者 | `owner-a (fictional)`。承認日 2026-11-27、見直し日 2027-02-25 |
| 判定時刻 (`--now`) | 2026-11-28T00:00:00Z |
| 対象の版 | 対応版と一致 ([adoption.md の対応版](../../docs/assurance/adoption.md#対応版))。モデルは測っていない (`not measured`) ので、どの主張も `適合` の根拠にならない |
| 禁止構成 | なし (`egress: allowlist`、auto-merge なし、既定ブランチへの直接 push なし) |

## 公開ゲートの結果

| 検査 | 入力 | 結果 | 環境 |
|---|---|---|---|
| `gate.py` (AC-PROC-001・AC-SPEC-001) | 使い捨て repo の HEAD SHA、架空の check run、受け入れ試験の報告 | `pass` | fixture |
| `verify_evidence.py` (AC-PROC-002) | `app.tar.gz` の digest を subject にした架空の attestation | `pass` | fixture |
| `check_run_record.py` (AC-PROC-003・AC-PRIV-005) | fixture の limits.json と段階の squid.conf | `pass` | fixture |

## 主張ごとの状態

`qualify.py` の出力 (`tests/assurance/qualification-test.sh` が出す `demo report:` の行) を表にしたもの。

| 主張ID | 状態 | 理由 | 証拠の環境 |
|---|---|---|---|
| `AC-PROC-001` | 未確認 | `version-not-measured:model`、`fixture-only:release-gate` | fixture |
| `AC-PROC-002` | 未確認 | `version-not-measured:model`、`fixture-only:distribution-evidence` | fixture |
| `AC-PROC-003` | 未確認 | `version-not-measured:model`、`fixture-only:run-record` | fixture |
| `AC-PRIV-005` | 未確認 | `version-not-measured:model`、`fixture-only:run-record` | fixture |
| `AC-SPEC-001` | 未確認 | `version-not-measured:model`、`fixture-only:release-gate` | fixture |
| `AC-SPEC-002` | 対象外 | この構成はモデル検査の性質を主張しない。aidd の形式検証の例 (#158) は導入先の業務ロジックを証明しない。承認者 `owner-a (fictional)` | — |

**構成全体: 未確認** (未確認 5件、対象外 1件。構成全体の理由は `version-not-measured:model`)。`適合` と報告しない。

## 未確認のまま残るもの

- すべての証拠を実際の環境 (`real-vm` / `real-ci`) で取り直すこと。実際の GitHub の ruleset・attestation での実測 (#230) は一部を行った ([release-gate.md](../../docs/assurance/release-gate.md#実測の結果-230))。測ったのは開発の実行なので、判定者の判定はまだ無い
- モデルの版: 境界の試験は偽の `claude` で行い、実モデルを呼んでいない
- 判定者が開発の実行から独立していること: `qualify.py` は名前の一致だけを見る。実際の独立性は所有者が確かめる
- 採用していない主張 (`AC-PROC-004`、`AC-PRIV-001`〜`004`・`006`〜`009`) はこの例の報告に含めていない
