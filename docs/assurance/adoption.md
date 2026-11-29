# 導入から公開までの適合判定 (adoption)

[README に戻る](../../README.md) / 主張の体系: [保証条件と責任分担](contract.md) / 公開ゲート: [release-gate.md](release-gate.md) / 証跡: [evidence.md](evidence.md) / 隔離と通信: [runtime-boundary.md](runtime-boundary.md) / 権限: [access-separation.md](access-separation.md) / 境界試験: [boundary-results.md](boundary-results.md) / 運用: [operations.md](operations.md) / 例: [`examples/assurance/qualification/`](../../examples/assurance/qualification/)、[報告の例](../../examples/assurance/qualification-report.md)

## いつ使うか

導入先が明示選択の保証構成を採用し、その構成の主張ごとの状態を `適合` / `不適合` / `未確認` / `対象外` で報告するとき。`/aidd:doctor --assurance <qualification.json>` がこの文書の判定規則で報告を出す。

通常の aidd の利用 (skill・hook・引数なしの `/aidd:doctor`) はこの文書の対象外で、何も変わらない。doctor は `--assurance` を明示したときだけ適合判定を行い、それ以外では一律の拒否や警告を足さない。

## この文書が宣言しないこと

- aidd は適合を判定しない。判定は導入先の所有者が指名した、開発の実行と分けた判定者 (人、または信頼する CI の検証 job) が行う。[`qualify.py`](../../examples/assurance/qualification/qualify.py) と doctor は、判定者の判定が規則を満たしているかを検査して報告するだけで、自分で `適合` を決めない
- この文書と例のどれも、実際の構成の `適合` を宣言しない。[報告の例](../../examples/assurance/qualification-report.md) は、使い捨ての repo と架空の入力 (fixture) で公開ゲートを通した実証で、すべての主張が `未確認` になる
- fixture だけでの成功を、実際の VM・実際の CI での成功として報告しない。証拠ごとに `environment` (`fixture` / `real-vm` / `real-ci`) を記録し、`fixture` の証拠は `適合` の根拠にしない
- [形式検証の例](formal-methods.md) (#158) の成功は、aidd の例の状態機械について有限範囲で性質が成り立つことを示すだけで、導入先の業務ロジックの正しさを示さない。導入先が `AC-SPEC-002` を主張するには、導入先の性質・モデル・実装との対応の検査を自分で用意する。用意しないなら `AC-SPEC-002` は `対象外` (理由と承認者を書く) にする
- 業務上の正しさ・全入力への適合を、AI のレビューの合格やテストの成功だけで宣言しない ([証拠の要件](contract.md#証拠の要件))

## 状態の対応

報告は issue #161 の4つの語を使う。[contract.md の状態](contract.md#状態) との対応は次のとおり。

| 報告の語 | contract.md の状態 | 補足 |
|---|---|---|
| `適合` | `適合` | 下の [適合の条件](#適合の条件) をすべて満たすときだけ |
| `不適合` | `不適合` | 証拠が失敗した、判定者が不適合と判定した、主張に反する禁止構成がある |
| `未確認` | `未検証` | 上のどれでもないすべて。証拠が無い・fixture だけ・期限切れ・digest 不一致・判定者が開発の実行と同じ、など |
| `対象外` | `対象外` | 理由があり、導入先の所有者か承認者が承認した主張だけ。無ければ `未確認`。禁止構成が反する主張は `不適合` |

`期限付き例外` は例外の下の状態 (`未確認` か `不適合`) で報告する。例外は `適合` にならない。例外の記録は [主張の記録の雛形](../../templates/assurance-claims.md.template) に書き、この報告は例外を数えない。

構成全体は、採用した主張がすべて `適合` か `対象外` (少なくとも1つは `適合`) のときだけ `適合`。1つでも `不適合` があれば `不適合`、それ以外は `未確認` にする ([構成全体の報告](contract.md#構成全体の報告))。

## 適合の条件

`qualify.py` は、主張ごとに次のすべてを満たすときだけ `適合` と報告する。1つでも欠ければ `未確認` (失敗・禁止構成は `不適合`) にし、理由を reason code で出す。

| 条件 | 満たさないときの reason |
|---|---|
| 判定者が `適合` と判定し、判定者が開発の実行 (`development_executor`) と違う。判定日時は未来でなく、証拠の取得日時より後 | `not-judged-suitable`、`evaluator-is-executor`、`missing-field:verdict`、`evaluated-in-future`、`evaluated-before-evidence` |
| 導入先の承認 (所有者・承認者・承認日・見直し日・主張の一覧) が揃い、承認者が開発の実行でなく、主張が承認の一覧にあり、承認日が未来でなく、見直し日を過ぎていない | `missing-field:adopter_approval.*`、`approver-is-executor`、`not-approved`、`approval-in-future`、`approval-review-overdue` |
| 対象の版 (モデル・OS・基盤・ハーネス・policy) が対応版と一致し、どれも「測っていない」と書いていない (NFKC で正規化し、空白・`-`・`_` を揃えたうえで `not measured`・`unknown`・`n/a`・`TBD`・`未確認`・`未実施`・`不明` などを含まず、英数字を1文字以上含む) | `version-mismatch:<項目>`、`version-not-measured:<項目>`、`missing-field:supported_versions.<項目>` |
| 証拠が既知の種類で、その種類が裏付けられる主張に使われている (下の [証拠の種類](#証拠の種類)) | `evidence-invalid:<種類>`、`evidence-not-for-claim:<種類>` |
| 証拠のファイルが設定ファイルのディレクトリの中にあり (絶対パス・`..`・外を指すリンクは不可)、記録した sha256 と一致し、その検査の出力の形 (キーの組・`verdict` と `reasons` の整合) を持ち、`pass` で、対象に対するもの。`--artifact` を渡したときは、その成果物の digest も対象と一致する | `evidence-path-outside`、`evidence-missing`、`evidence-tampered`、`evidence-invalid`、`digest-mismatch`、`missing-field:target.source_sha`、`artifact-digest-mismatch` (`evidence-failed` は `不適合`) |
| 証拠が有効期間内で、有効期間が90日以下 | `expired`、`collected-in-future`、`validity-too-long` |
| 証拠が実際の環境 (`real-vm` / `real-ci`) で取ったもの | `fixture-only`、`unknown-environment` |
| 必須項目 (主張の限界、`AC-SPEC-*` は要件の追跡) がある | `missing-field:limits`、`missing-field:trace` |
| 構成に禁止された設定が無い (外向き通信が `allowlist` でない、auto-merge、既定ブランチへの直接 push) | `forbidden-config:<設定>` (その設定が反する主張は `不適合`、ほかの主張も `適合` にしない)。設定の欠落は `missing-field:settings.<設定>` |

判定者・承認者・開発の実行の名前は、NFKC で正規化し、見えない書式文字 (ゼロ幅の空白など) を除き、空白・`-`・`_` を揃え、大文字・小文字を区別せずに比べる。

`対象外` は、理由があり、`not_applicable.approver` が導入先の所有者か承認者 (開発の実行ではない) で、主張が承認の一覧にあるときだけ出す。設定の欠落と、承認の欠落・未来の承認日・見直し日の超過があるときも出さない。満たさなければ `未確認` (`missing-field:not_applicable`、`approver-is-executor`、`not-applicable-not-by-adopter`、`not-approved`、`missing-field:settings.*`、`missing-field:adopter_approval*`、`approval-*`)。禁止構成が反する主張は `対象外` にせず `不適合` にする (例: 外向き通信が `open` の構成の `AC-PRIV-005`)。

### 証拠の種類

| 種類 (`kind`) | 検査の出力 | 対象との照合 | 裏付けられる主張 |
|---|---|---|---|
| `release-gate` | [gate.py](../../examples/assurance/github/gate.py) の `{verdict, target_sha, reasons}` | `target_sha` が設定の `target.source_sha` と一致 | `AC-PROC-001`、`AC-SPEC-001` |
| `distribution-evidence` | [verify_evidence.py](../../examples/assurance/evidence/verify_evidence.py) の `{verdict, reasons, artifact_digest, run}` | `artifact_digest` が `target.artifact_digest` と一致。`pass` なら `run` がある | `AC-PROC-002` |
| `run-record` | [check_run_record.py](../../examples/assurance/runtime/check_run_record.py) の `{verdict, reasons, info}` | 出力に対象の識別子が無いので、判定者が記録した `subject_digest` だけで結ぶ | `AC-PROC-003`、`AC-PRIV-001`〜`005` (検査の docstring が示す範囲) |

これ以外の種類は `evidence-invalid` にする。残る限界:

- `qualify.py` は出力の形と値を見るだけで、その検査が実際に実行されたかは確かめない。出力を書けた人は `pass` の出力を作れる。出力の出どころ (信頼する CI の artifact・証跡) は判定者が確かめる
- `run-record` は実行の記録 (HostConfig・後片付け・squid の規則) で、`AC-PRIV-*` について contract.md が求める「外側から直接試して拒否された実測」([証拠の要件](contract.md#証拠の要件)) ではない。`qualify.py` は probe の結果を種類として持たないので、`AC-PRIV-*` の probe は判定者が [境界試験の結果](boundary-results.md) などで別に確かめる。`run-record` の出力には対象の SHA・digest が無く、対象との結び付きは判定者の記録による
- `AC-PROC-004`・`AC-PRIV-006`〜`009`・`AC-SPEC-002` と、導入先が足した `AC-*-L*` を裏付ける種類はまだ無い。これらは `対象外` にしない限り `未確認` のままである
- `version-not-measured` は決まった語を探すだけで、書かれた版が本当に測った値かは確かめない。一覧にない言い方は通る

読めない入力・重複した主張・承認の一覧にあるのに記録が無い主張は、構成全体を `未確認` にし (`invalid-input:`)、`適合` を出さない。

## 導入から公開までの流れ

1. **構成を選ぶ** (所有者): [contract.md の採用の条件](contract.md#採用の条件) に従い、構成ID・採用する主張・判定者を決め、[主張の記録の雛形](../../templates/assurance-claims.md.template) に記入して承認する
2. **対応版と限界を書く** (所有者): 下の [対応版](#対応版) のうち使う版を `supported_versions` に、主張ごとの限界を `limits` に書く。[設定の例](../../examples/assurance/qualification/qualification.json) を写して使う
3. **作業する** (開発の実行): 隔離した実行基盤 ([runtime-boundary.md](runtime-boundary.md)) で作業し、PR を作る。開発の実行は判定欄・承認欄・例外を書かない
4. **公開ゲートを通す** (CI): 必須検査と受け入れ試験を対象 SHA で実行し ([release-gate.md](release-gate.md))、配布物の証跡を検証する ([evidence.md](evidence.md))。実行の記録を検査する ([check_run_record.py](../../examples/assurance/runtime/check_run_record.py))
5. **判定する** (判定者): 各検査の出力 (JSON) の sha256・対象の digest・取得日時・有効期限・環境を記録し、主張ごとに判定する。`AC-SPEC-*` は、issue-implement の完了報告の要件対応表 (原要件 → 観点 → テスト → 実行結果。#124) を `trace` に引用する
6. **報告する**: `/aidd:doctor --assurance <qualification.json>` で主張ごとの状態と構成全体を出す。doctor の hook の確認 (`--hooks`、#123) の結果は、hook が fail-open の助言であるため主張の証拠にしない ([contract.md](contract.md#この文書が宣言しないこと))
7. **失効を見る**: [失効条件](contract.md#失効条件) が起きたら [運用手順](operations.md) で再検証する。期限切れの証拠は `qualify.py` が自動で `未確認` にする

## 対応版

aidd の参照構成で実測した版 ([runtime-selection.md](runtime-selection.md)、[boundary-results.md](boundary-results.md#1-対象と版))。これ以外の版は `未確認` である。

| 項目 | 版 | 限界 |
|---|---|---|
| モデル | 未確認 | 境界の試験は偽の `claude` で行い、実モデルを呼んでいない。モデルを変えても境界の主張は変わらない想定だが、実測していない |
| OS・CPU | macOS 26.7.3 (arm64) のホスト、OrbStack 2.2.5 の Linux VM (カーネル 7.2.12-orbstack) | Docker Desktop・Linux ホスト・x86_64 は未確認 |
| 実行基盤 | Docker Engine 29.8.2、作業ごとのコンテナ、段階ごとの squid 5.7 (aidd-autopilot) | VM の root はコンテナの root と同じ。hypervisor の侵害は前提の外 |
| ハーネス | runner image の Claude Code 2.1.216 | ほかのハーネスでは未確認 |
| policy | 導入先の `gate-policy.json`・`policy.json`・ruleset の digest | GitHub 側の実際の設定は #230 で一部を実測した ([release-gate.md](release-gate.md#実測の結果-230)、[evidence.md](evidence.md#実測の結果-230))。承認者を要する項目と merge queue は一部を実測した。required workflow (有料) とチームのメンバーの承認で `required_reviewers` が満たされることは未確認 |

## 主張ごとの限界

| 主張ID | 証拠 | 限界 |
|---|---|---|
| `AC-PROC-001` | gate.py の出力 | 方針に書いた必須検査だけを判定する。方針に無い検査は見ない |
| `AC-PROC-002` | verify_evidence.py の出力 | `gh attestation verify` の後に使う。署名そのものは検査しない |
| `AC-PROC-003` | check_run_record.py の出力 | 記録された HostConfig と後片付けの残数だけ。run のラベルが無い資源は数えない |
| `AC-PROC-004` | 演習の記録と recovery-test.sh ([operations.md](operations.md)) | 実際の環境での停止・失効の演習は未実施 |
| `AC-PRIV-001`〜`007` | 実行基盤の外側からの probe ([boundary-results.md](boundary-results.md)) | 許可した宛先への漏えいはドメインの制限では防げない。モデルのトークンはモデルの子プロセスから読める |
| `AC-PRIV-008`・`009` | ruleset・署名 job の設定 ([release-gate.md](release-gate.md)、[evidence.md](evidence.md)) | GitHub 上の実効設定は一部を実測した (#230、[release-gate.md](release-gate.md#実測の結果-230)・[evidence.md](evidence.md#実測の結果-230))。承認者を要する項目は一部を実測した。fine-grained PAT に絞ったエージェントの token の側は未確認 |
| `AC-SPEC-001` | 受け入れ試験と gate.py の報告、要件の追跡 | 基準に書かれていない振る舞いは主張しない |
| `AC-SPEC-002` | 導入先が用意する性質・モデル・対応の検査 | aidd の形式検証の例は導入先の業務ロジックを証明しない |

## 承認の責任

- 構成の採用・判定者の指名・`対象外` と例外の承認・見直し日の設定は、導入先の所有者の責任である ([責任分担](contract.md#責任分担))。委任しても承認の責任は残る
- `qualify.py` は、承認者や判定者が開発の実行と同じ名前のときに `適合` / `対象外` を出さない。ただし名前が本当に別人・別の仕組みかは検査できない。判定者の独立性は所有者が確かめる
- 有料の環境や管理権限が要る実証 (実際の GitHub の ruleset・attestation、#230) は、所有者の承認を得てから行う。#230 は承認を得て一部を実測した (有料の機能と fine-grained PAT に絞ったエージェントの token の側は未確認)。証拠の無い主張は `未確認` のままにする

## 実証 (使い捨ての repo)

[`tests/assurance/qualification-test.sh`](../../tests/assurance/qualification-test.sh) が、導入先を模した使い捨ての repo で次を行う。ネットワーク・GitHub・実際の repo の設定・モデルは使わない。

1. 一時ディレクトリに `git init` し、変更を1つコミットして、その commit から配布物 (`app.tar.gz`) を作る (remote は無い)
2. その commit の SHA で gate.py (架空の check run と受け入れ試験の報告)、その配布物の digest で verify_evidence.py (gh が検証した後の形の架空の attestation)、fixture の limits.json と squid.conf で check_run_record.py を実行する。3つとも `pass`
3. 出力の sha256 と配布物の digest を [設定の例](../../examples/assurance/qualification/qualification.json) に入れて `qualify.py` を実行する。証拠がすべて `fixture` で、モデルの版を測っていないので、採用した主張はすべて `未確認` (`fixture-only` と `version-not-measured:model`)、`AC-SPEC-002` は `対象外`、構成全体は `未確認` になる。結果は [報告の例](../../examples/assurance/qualification-report.md)
4. 規則の試験として、環境の欄を `real-ci` に、モデルの版を架空の測った値に書き換えた合成の入力で `適合` になること、そこから判定者 = 開発の実行 (大文字・小文字や空白の違いを含む)・必須項目の欠落・期限切れ・禁止構成・digest 不一致・別の commit の gate の出力・証拠の改ざん・証拠の失敗・形の違う出力・主張に合わない種類・測っていない版・未来の日時・設定のディレクトリの外の証拠などのどれか1つを入れると `適合` にならないことを確かめる。この `real-ci` とモデルの版は規則を試すための合成の値で、実際の CI で取った証拠や実測した版ではない

この実証は公開ゲートを通す手順と規則が動くことを示すだけで、実際の VM・CI・GitHub での成功を示さない。
