# 失効・再検証・緊急停止と復旧の運用手順 (operations)

[README に戻る](../../README.md) / 主張の体系: [保証条件と責任分担](contract.md) / 公開ゲート: [release-gate.md](release-gate.md) / 証跡: [evidence.md](evidence.md) / 隔離と通信: [runtime-boundary.md](runtime-boundary.md) / 権限: [access-separation.md](access-separation.md) / 例: [`examples/assurance/operations/`](../../examples/assurance/operations/)

## いつ使うか

明示選択の保証構成で、次のどれかが起きたとき。

- [失効条件](contract.md#失効条件) のどれかに当たった (対象版の変更、前提の崩れ、証拠の期限切れ、証拠の改ざん・不一致)
- 進行中の run を止める、資格情報を失効させる、配布物を回収する、前の版へ戻す必要がある
- 監査記録の保持・閲覧・削除、例外の期限を決める・見直す

通常の aidd の利用 (skill・hook・`/aidd:doctor`) は、この文書の対象外で何も変わらない。

## この文書が宣言しないこと

- この文書は手順と記録の形を定めるだけで、どの主張も判定しない。すべての主張は `未検証` のままである。演習 (drill) の記録は証拠の**候補**であり、判定者が読んで所有者が承認するまで `適合` の根拠にならない ([証拠の要件](contract.md#証拠の要件))
- 緊急停止・資格の失効・配布物の回収は、この文書では**記述するだけで実行しない**。実行は所有者 (または所有者が指名した担当者) が、対象の環境で行う
- 利用先のデータのバックアップ・復元試験・復旧目標 (RPO/RTO) は、**利用先 (導入先) の責任**であり、aidd と実行基盤は担わない。[復旧の分担](#復旧の分担開発環境の破棄と利用先のデータ復旧) を参照

## 主張との対応

| 主張ID ([contract.md](contract.md)) | この文書が示すこと | 証拠 (演習・試験の所在) | 判定に足りないもの |
|---|---|---|---|
| `AC-PROC-004` | 失効条件が起きたときに、影響する主張を `未検証` に戻し、無効な証跡で公開を再開しないための再検証の範囲・責任者・手順 ([再検証のマトリクス](#再検証のマトリクス))、緊急停止と資格失効の手順 ([緊急停止と資格失効](#緊急停止と資格失効の手順))、rollback の検証 ([rollback](#rollback)) | 架空の入力で、失効の後に gate と evidence の検査が拒否し、正しい入力に戻すと通ることを確かめる [`tests/assurance/recovery-test.sh`](../../tests/assurance/recovery-test.sh)。使い捨て環境の実 Docker での停止・失効の試験 (aidd-autopilot の `tests/docker/ops-stop.test.ts`・`ops-stop-two-process.test.ts`・`ops-revoke.test.ts`・`ops-verify-images.test.ts`、chun-mura/aidd-autopilot#10。記録は同 PR の `docs/verification/2026-11-28-assurance-operations-drill.md`)。演習の記録の雛形 [`examples/assurance/operations/drill-record.md`](../../examples/assurance/operations/drill-record.md) | 実際の GitHub での token の revoke (#230)、実モデル token での演習、所有者の承認後の実環境での演習。判定者による判定と所有者の承認 |

`AC-PROC-004` の証拠は次の2つで構成する。

1. **演習の記録**: 使い捨て環境で、停止・失効・回収・rollback を行った記録 (雛形 [drill-record.md](../../examples/assurance/operations/drill-record.md))
2. **gate と evidence の検査の記録**: [`recovery-test.sh`](../../tests/assurance/recovery-test.sh) の出力と、対応する fixture (`release-gate-test.sh`・`evidence-test.sh`)

どちらも、それだけでは `適合` にならない。`recovery-test.sh` は fixture だけの成功であり、実環境の成功として報告しない ([証拠の要件](contract.md#証拠の要件))。

## 再検証のマトリクス

失効条件のうち「対象版に書いたもの」の変更ごとに、影響する主張・再実行する試験と記録・責任者・証拠の期限を定める。

**責任者の読み方**: 所有者 = 採用・承認と再検証の指示 ([責任分担](contract.md#責任分担))、判定者 = 開発の実行と分けた人か仕組みで、再検証の結果を判定する、開発の実行 = エージェントのセッションや担当者が試験を実行して記録を作る。開発の実行の記録は証拠にはなるが、判定にはならない。

**証拠の期限**: 雛形に主張ごとの期限が無いときの既定は**90日** ([失効条件](contract.md#失効条件))。配布の証跡は、検証の実装が `max_age_days` (既定の policy では 30 日) を持つので、それより短い期限で判定する ([evidence.md](evidence.md#配布側の判定))。

| 変更 (対象版の項目) | 未検証に戻る主張 | 再実行する試験・記録 | 責任者 | 証拠の期限 |
|---|---|---|---|---|
| **OS** (ホストの macOS、VM の Linux カーネル) | `AC-PROC-003`、`AC-PRIV-001`〜`AC-PRIV-007` (実 Docker で測った主張のすべて。`AC-PRIV-006`・`AC-PRIV-007` は `host-exposure.test.ts`・`publish.test.ts` の主張) | aidd-autopilot の `npm run test:docker` (`AIDD_DOCKER_TESTS=1`、イメージを再ビルドしてから)。実行記録を `docs/verification/` の新しい日付の文書に残す。`bash tests/assurance/recovery-test.sh` | 開発の実行 (記録)、判定者 (判定)、所有者 (承認) | 90日 |
| **OrbStack / 実行基盤** (版・設定・資源配分) | 同上。加えて `AC-PRIV-003` (VM の資源 = tmpfs の合計の前提) | 同上。`limits.json` の実 run の記録を `check_run_record.py --limits <run>/limits.json` で検査 (実 run の記録は現在の証拠に無い: 未確認) | 同上 | 90日 |
| **Docker Engine** (版) | `AC-PROC-003`、`AC-PRIV-001`〜`AC-PRIV-007` (実 Docker の試験の主張) | `npm run test:docker`。`check_run_record.py` で `limits.json` を検査 | 同上 | 90日 |
| **squid / proxy image** (digest) | `AC-PRIV-005`、`AC-PRIV-006` (通信の既定拒否) | `npm run test:docker` (`network.test.ts`)。`check_run_record.py --squid-conf <stage>/squid.conf` (`runtime-record-test.sh` の squid 規則)。proxy image の digest を新しい値で記録 | 同上 | 90日 |
| **runner image / harness の Claude Code 版** (digest、`@anthropic-ai/claude-code` の版) | `AC-PROC-003`、`AC-PRIV-002`、`AC-PRIV-006`、`AC-PRIV-007`、`AC-SPEC-001` (成果物を作った harness の版が変わるため) | `npm run test:docker` (`host-exposure.test.ts`、`publish.test.ts`)。`AC-SPEC-001` は [acceptance.md](acceptance.md) の試験を新しい成果物に対して再実行 (`bash tests/assurance/acceptance-test.sh` は fixture だけ) | 開発の実行、判定者 | 90日 |
| **モデル** (モデル名・版、認証方式) | `AC-SPEC-001`、`AC-PRIV-006` (モデル token の扱い)、model data policy の承認 (記録の承認日が古くなる) | 受け入れ試験の再実行。[access-separation.md](access-separation.md) の資格情報の試験。モデルへ送るデータの分類と承認 (`repository_model_data_policies`) の再承認 | 所有者 (承認)、判定者 | 90日 |
| **policy: gate-policy.json** (必須の check の名前・app id・`same_run`・`require_report`) | `AC-PROC-001`、`AC-PRIV-008` | `bash tests/assurance/release-gate-test.sh` (fixture 30通り・静的検査・突然変異の検出)。導入先の実 repo での ruleset の実測 ([release-gate.md](release-gate.md#実測の結果-230)。一部を実測済み) | 所有者 (承認)、判定者 | 90日 |
| **policy: evidence policy.json** (`signer_digest`・`criteria_digest`・`max_age_days`・`source_ref_pattern`・`runner_environment`) | `AC-PROC-002`、`AC-PRIV-009` | `bash tests/assurance/evidence-test.sh` (fixture 35通り)。`verify_evidence.py` を、新しい `gh attestation verify --format json` の出力で実行 | 所有者 (承認)、判定者 | 90日 (`max_age_days` は別に 30 日) |
| **egress lists** (`config/egress/*.txt`、`egress_allowlist`、`AP_EGRESS_DEFAULT_DOMAINS`) | `AC-PRIV-005`、`AC-PRIV-006` (許可先の追加・削除) | `npm run test:docker` (`network.test.ts`)。`check_run_record.py --squid-conf` の allowed_dst の規則。許可先ごとのデータ送信の承認 | 所有者 (承認)、判定者 | 90日 |
| **config** (`~/.aidd-autopilot/config.json` の上限・`egress`・`container_*`・`runner_github_token_expires_at`) | `AC-PRIV-003`、`AC-PRIV-007` (期限の gate) | `npm run test:docker` (`limits.test.ts`、`publish.test.ts`)。controller の gate の試験 (aidd-autopilot `apps/controller/test/main.test.ts`、`chun-mura/aidd-autopilot#10`) | 所有者、開発の実行 | 90日 |
| **dependencies** (aidd-autopilot の npm 依存、runner image 内の依存、`deps` 段階の許可レジストリ) | `AC-PROC-003`、`AC-PRIV-005`、`AC-PRIV-004` (依存取得の経路) | `npm run test:docker` と `npm test`。`deps` の許可先の見直し | 開発の実行、判定者 | 90日 |
| **aidd の版** (`.claude-plugin/plugin.json` の version、skill・hook・テスト) | 配布・検証の試験を行った版に結ぶ主張のすべて。特に `AC-SPEC-001`・`AC-SPEC-002`・`AC-PROC-004` の手順 | `bash tests/assurance/recovery-test.sh` と、所属する試験 (`acceptance-test.sh`・`release-gate-test.sh`・`evidence-test.sh`・`runtime-record-test.sh`) を `.claude/CLAUDE.md` の一覧どおりに実行。形式検証は `bash tests/assurance/formal-test.sh` (手動) | 開発の実行、判定者 | 90日 |
| **受け入れ基準** (`criteria.md`・`api.py`・`acceptance_test.py`・`approved.sha256`・`requirements.md`) | `AC-SPEC-001`、および `AC-PROC-001`・`AC-PRIV-008` (基準は gate の判定の入力) | 新しい `approved.sha256` の承認 (所有者が承認し、承認者を実装者と分ける)。acceptance の試験を新しい基準で、保護された base から実行 ([acceptance.md の導入手順](acceptance.md#導入手順)、手順8) | 所有者 (承認)、判定者 | 基準の承認ごとに新しく定める。承認の記録の期限は 90日 |
| **形式検証の対象** (性質・状態機械・実装の遷移) | `AC-SPEC-002` | `bash tests/assurance/formal-test.sh` (手動、Java が必要)。トレース検査 ([formal-methods.md の再検証の条件](formal-methods.md#再検証の条件)) | 開発の実行、判定者 | 90日 |

### 失効条件と再検証の関係

- 失効条件に当たったら、影響する主張の状態を**直ちに `未検証` に戻す**。再検証が済み、判定者が判定し、所有者が承認するまで、その主張を `適合` と報告しない
- 1つの変更が複数の主張に影響するときは、マトリクスの行を全部読み、和集合を再検証する。片方の行の試験が通っても、もう片方の主張は戻ったままである
- 証拠の期限切れは、変更が無くても起きる。期限の日付を記録の先頭に書き、期限の前に再検証を予定する

## 公開を止める条件 (無効な証跡で公開を再開させない)

`AC-PROC-004` の中心の要件は、失効の後に配布・公開が続かないことである。次の検査が、それを機械的に止める。

| 検査 | 止める状況 | 拒否の理由 (コード) | 試験 |
|---|---|---|---|
| [`gate.py`](../../examples/assurance/github/gate.py) | 古い SHA の check run、報告が無い、基準の digest が変わった、報告が失敗を含む | `stale-sha:<名前>`、`missing-report`、`report-criteria-mismatch`、`report-failed` など ([判定の規則](release-gate.md#判定の規則)) | `release-gate-test.sh`、`recovery-test.sh` |
| [`verify_evidence.py`](../../examples/assurance/evidence/verify_evidence.py) | 期限切れ (`max_age_days` を過ぎた)、基準の digest が policy と違う、配布物の digest が一致しない、署名元・source・ref が違う | `stale-evidence`、`input-mismatch`、`digest-mismatch:<種類>`、`signer-mismatch`、`source-mismatch`、`ref-mismatch` ([配布側の判定](evidence.md#配布側の判定)) | `evidence-test.sh`、`recovery-test.sh` |
| [`check_run_record.py`](../../examples/assurance/runtime/check_run_record.py) | 実 run の `limits.json` が effective 値と違う、teardown の残り、squid 規則の違反 | `limits-mismatch:<段階>:<項目>`、`teardown:leftovers`、`squid:*` ([外部検査](runtime-boundary.md#5-外部検査-check_run_recordpy)) | `runtime-record-test.sh` |

**注意**: これらは、入力が正しいかどうかを判定するもので、入力の出どころ (誰が作ったか) を保証しない。`verify_evidence.py` は署名を検証しない ([evidence.md の限界](evidence.md#限界))。gate と evidence の検査を、所有者が管理する場所 (policy リポジトリ) から読ませることが、前提である ([release-gate.md の信頼の分け方](release-gate.md#信頼の分け方))。

## 緊急停止と資格失効の手順

**この節は手順を記述するだけで、実行しない。** 実行は所有者または所有者が指名した担当者が、対象の環境で、使い捨ての環境から始めて行う。

### 1. 進行中の run を止める

| 手順 | 操作 | 確かめること |
|---|---|---|
| 1 | 新しい dispatch を止める。aidd-autopilot の dispatch gate を閉じる (設定を変えるか、gate を止める) | `bin/aidd-autopilot controller status` で新しい run が始まっていないこと |
| 2 | 進行中の run を止める | `bin/aidd-autopilot controller stop --reason "<理由>"` (chun-mura/aidd-autopilot#10)。先に停止の marker を書き、進行中の run を後始末してから理由つきで blocked にする。各段階の container を起動する前と公開の前に marker を確かめ、停止の後は公開しない。ただし、marker の確認と publish 段階の起動が競合した run は、停止の前に branch を push していることがある。停止の出力の `runs[].branch` を remote で確かめ、あれば削除する。停止の間は dispatch しない。待ち時間 (30秒) を過ぎても終わらない run が残ると `pending_runs` を出して終了コード 1 で戻る。marker を書けなかったときも終了コード 1 である。どちらも停止の完了ではないので、`controller status` で残りを確かめる。解除は `controller resume` で、終わっていない run や label の付いたリソースが残っていれば拒否される |
| 3 | 残った container・volume・network を掃除する | run の label で数える。`teardown` の残数が 0 になること (`check_run_record.py` の `teardown:clean`) |
| 4 | 止めた run の記録を残す | `limits.json`、各段階の終了コード・`timed_out`・`oom_killed`、teardown の残数 |

**Docker 環境の注意**: 停止は、Docker の run の label に一致するものだけを対象にする。ホストの他のコンテナ・volume は触らない (AC-PRIV-001 の境界の外)。

### 2. 資格情報を失効させる

資格情報ごとに、失効させる場所を分けて書く。aidd は失効を実行しない。

| 資格情報 | 持ち主と失効させる場所 | 失効の確かめ方 |
|---|---|---|
| runner の GitHub token (publish 段階、fine-grained PAT) | GitHub の Settings で、その PAT を revoke する | 同じ token で `git push` と GitHub API が 401 になること 。revoke の前後で publish が止まり、別の token に切り替えないことは、aidd-autopilot の `tests/docker/ops-revoke.test.ts` (chun-mura/aidd-autopilot#10) で、架空の token の期限切れと remote の拒否を使って確かめた。実際の GitHub での revoke は未確認 (#230 では測っていない) |
| controller の GitHub token (Issue・PR の操作、ruleset の読み取り) | 同上。controller 用の PAT は runner 用と別 | 同上 |
| model token (OAuth token または API キー、agent 段階) | Anthropic の Console で、その API キーを無効化する、または OAuth の認可を取り消す | API 呼び出しが拒否されること |
| 署名 (Sigstore の keyless) | 保存する鍵は無い。発行の停止 (release の tag を作らない、`provenance.yml` の呼び出しを止める) で足りる | tag の push と `attest` job が動かないこと |

- revoke の後、**別の token に切り替えない**。aidd の期限切れの扱いと同じく、run は blocked で止まり、人が確かめる ([access-separation.md](access-separation.md#期限切れ失効付与の失敗))
- 失効の時刻・実施者・確かめた結果を演習の記録に書く。token の値そのものは書かない

### 3. 無効な証拠で公開が再開しないことを確かめる

1. 公開の経路 (release の workflow・`provenance.yml`) を止めた状態で、[公開を止める条件](#公開を止める条件無効な証跡で公開を再開させない) の検査を、失効の後の入力で実行する
2. gate が `fail` で止まり、evidence の検査が `fail` で止まることを記録する
3. 公開を再開するには、影響する主張の [再検証](#再検証のマトリクス) を済ませ、判定者の判定と所有者の承認を得る

## rollback

### 対象と検証

rollback は、前の版の**digest**を検証してから戻す。版の名前 (tag や image の名前) だけで戻さない。

| 対象 | 検証すること | 確かめ方 |
|---|---|---|
| runner image | digest が [runtime-boundary.md の対象版](runtime-boundary.md#3-対象版) の記録と一致すること | `sha256:` 付きの digest を、記録の値と比べる。一致しなければ戻さない 。`bin/aidd-autopilot controller verify-images` (chun-mura/aidd-autopilot#10) が、手元の image が固定した digest と一致するかを確かめる。dispatch の前にも同じ検査が走る。rollback は、前に固定した digest に config を戻して、この検査を通すこと |
| proxy image | 同上。squid の版 (5.7) の記録と一致すること | 同上 |
| aidd の release tag | tag が [evidence.md の規則](evidence.md#配布側の判定) を通ること | `verify_evidence.py` を、その tag の配布物と attestation で実行し、`pass` になること |

### 手順

1. 失効の原因を記録する。戻す先の版が失効の対象でないことを確かめる (戻す先の版にも失効条件が当たりうる)
2. 戻す先の digest を検証する (上の表)
3. 戻す変更を、reviewed deployment の変更として行う。aidd-autopilot の CLAUDE.md の方針どおり、revert のコミットと、pin した image・設定を戻す。運用上の rollback 用の別の launcher は作らない
4. 戻した後の版で、影響する主張を [再検証のマトリクス](#再検証のマトリクス) に従って再検証する。戻したことは、主張を `適合` に戻す理由にならない

### 開発環境の破棄と利用先のデータ復旧は別

| 区別 | 内容 | 担当 |
|---|---|---|
| **開発環境の破棄** | run の container・volume・network・作業領域を消す。一時的な状態で、保存すべきデータを持たない (設計上) | 実行基盤 (aidd-autopilot)。teardown の残数で確かめる |
| **利用先のデータ復旧** | 利用先のアプリケーションが持つデータ (DB など) のバックアップ、復元、復元試験、RPO (失っても良いデータの時間幅)、RTO (復旧までの時間) | **利用先 (導入先の所有者)**。aidd と実行基盤は担わない |

- 開発環境の破棄を、利用先のデータの削除・復元と混同しない。run の作業領域は、利用先の本番データを含まない前提 (架空のデータだけを扱う PoC の対象版) である
- 利用先が本番データを扱うときは、その復旧の計画・復元試験・RPO/RTO を利用先が定め、この文書の範囲外として記録する。aidd はそれを**証明しない**

### 復旧の記録

利用先のデータ復旧は、次の記録の形で残す (雛形: [`examples/assurance/operations/drill-record.md`](../../examples/assurance/operations/drill-record.md) の「利用先のデータ復旧」の節)。値は利用先が記入する。aidd が埋めた値は無い。

| 項目 | 記入する内容 |
|---|---|
| バックアップの対象・頻度・保存先 | 利用先が記入 |
| 復元試験の日時・結果・担当 | 利用先が記入 |
| RPO / RTO | 利用先の所有者が定めて記入。aidd は値を提案しない |
| 未確認の項目 | 未確認と書く |

## 監査記録

### 何を、どこに残すか

| 記録 | 中身 | 置き場所 | 読める人 |
|---|---|---|---|
| run の記録 (`limits.json`、各段階の終了・timeout・OOM、teardown の残数) | 段階ごとの HostConfig の上限、終了の状態。`Config.Env` は記録しない | aidd-autopilot の run の記録 (data_directory 配下、owner-only) | 所有者、判定者 |
| run の履歴 (outcome・コスト・時間・完了時刻) | 1 run ごとの記録 | aidd-autopilot の RunRecord (`<data_directory>/<mode>/runs/<run-id>.json`、0600)。現行の controller は別の履歴ファイルを書かない。run の終わりは RunRecord の状態で表す (chun-mura/aidd-autopilot#10 の `docs/verification/2026-11-28-assurance-operations-drill.md` §2) | 所有者、判定者 |
| 必須検査の結果 (check runs) | 対象 SHA、app id、結論、run の id | GitHub の check runs (`gh api` で取得) | リポジトリを読める人 |
| 配布の証跡 (attestation) | digest、source、workflow と run の識別子、試験の ID と結果 | GitHub の attestation と Sigstore の透明性ログ。**公開リポジトリでは消せないものとして扱う** ([evidence.md](evidence.md#保存しないもの保持期間アクセス権)) | 公開リポジトリでは誰でも |
| aidd の利用ログ | skill の利用回数、hook の判定 (`skill-gate.json`、`adapter-skips.json` など) | `~/.claude/aidd/` (hook は他の場所に書かない) | その端末の利用者 |
| 演習・再検証の記録 | 演習の日時、手順、結果、判定、承認 | 導入先の記録 ([drill-record.md](../../examples/assurance/operations/drill-record.md)) | 所有者、判定者 |

### 秘密の除外

- 監査記録に、資格情報の値 (token・API キー・SSH の鍵)、プロンプトの本文、Issue の本文、ログの本文、本番データ・顧客データを**入れない** ([証拠の要件](contract.md#証拠の要件)、[access-separation.md](access-separation.md))
- `Config.Env` と Docker の `Args`・`Labels` に秘密が出ないことは、`host-exposure.test.ts` で実 Docker により確かめる (AC-PRIV-006)
- 記録を読むときは、記録の中身が秘密を含まないことを確かめてから共有する。含んでいたら、その記録を直ちに閲覧できない場所へ移し、資格情報を失効させる ([緊急停止と資格失効](#緊急停止と資格失効の手順))

### 閲覧権限

- run の記録と配布の判定結果は、**所有者と判定者**だけが読む
- 判定者は、開発の実行 (エージェントの token を持つ主体) と分ける。エージェントは自分の記録を判定に使えない
- 公開リポジトリの attestation は、誰でも読める。公開にしたくない情報を名前・tag・ファイル名に入れない

### 保持期間と削除

| 記録 | 保持期間 | 削除の手順 |
|---|---|---|
| run の記録・履歴 | 導入先が定める。削除は `bin/aidd-autopilot controller prune --older-than <日数>` (chun-mura/aidd-autopilot#10) で行い、先に `--dry-run` で対象を確かめる。終わっていない run・停止の marker・読めない記録は消さない | 所有者の承認を得てから、retention のコマンドで削除。削除の日時と件数を記録する |
| GitHub の check runs・Actions の artifact | GitHub の既定 (Actions の artifact は `retention-days`、既定 7 日。[evidence.md](evidence.md#保存しないもの保持期間アクセス権)) | `retention-days` を設定し直す。確かめた値を記録する |
| attestation | **消せないものとして扱う** (公開リポジトリ)。GitHub 側の削除の可否は**未確認** | 削除できないことを前提に、記録しない・公開しないことで対処する |
| 演習・再検証の記録 | 主張の期限まで。書いていなければ90日 ([失効条件](contract.md#失効条件)) | 期限を過ぎたら、判定の根拠として使わないことを記録してから削除する |

保持期間の数値は、この文書では確定していない。導入先の所有者が決める。

## 期限付き例外

[期限付き例外](contract.md#期限付き例外) の運用は次のとおり。

- 理由・代わりの対策・期限 (**最長90日**)・承認者・例外の下の状態 (`未検証` か `不適合`) を書く
- 例外を設定・更新できるのは**導入先の所有者だけ**である。開発の実行 (エージェント) が書いた例外は無効とする
- 期限を過ぎたら、更新の承認が無い限り、例外の下の状態に自動で戻る。延長のたびに承認が要る
- カタログで `例外` が「不可」の主張 (`AC-PROC-001`・`AC-PROC-004`・`AC-PRIV-001`・`AC-PRIV-004`・`AC-PRIV-006`〜`AC-PRIV-009`) は例外にできない。`AC-PROC-004` の手順は、例外にできない主張そのものを扱う

## AC-PROC-004 の対応表

| 項目 | 内容 |
|---|---|
| 主張 | `AC-PROC-004`: 失効条件のどれかが起きたら、再検証が済むまで該当する主張を「適合」と報告せず、無効な証跡で公開を再開しない |
| 証拠を作る issue | #160 (S11)。この文書がその手順 |
| 証拠の種類 | (1) 演習の記録 (雛形 [drill-record.md](../../examples/assurance/operations/drill-record.md))。(2) gate と evidence の検査の fixture 試験 ([`recovery-test.sh`](../../tests/assurance/recovery-test.sh)、`release-gate-test.sh`、`evidence-test.sh`) |
| 現在の状態 | `未検証`。fixture の試験は実環境の演習ではない。使い捨て環境の実 Docker での停止・失効の試験は合格している (下の完了条件の表)。実 GitHub・実モデル token・実環境での演習は所有者の承認の後に行う (未確認) |
| 限界 | 試験は架空の入力で、gate と evidence の**入力の出どころ**は検証しない。rollback 先の digest の確認は、aidd-autopilot の `controller verify-images` (chun-mura/aidd-autopilot#10) に依存する。架空の digest の拒否と、dispatch が controller の作業の前に拒否することは aidd-autopilot の `ops-verify-images.test.ts` で試験済み。aidd 側の `check_run_record.py` は image digest を扱わないため、aidd の fixture では試験していない |
| 責任者 | 所有者 (手順の承認、演習の指示、例外の承認)、判定者 (演習の判定)、開発の実行 (試験の実行と記録) |

#160 の完了条件ごとの充足は次のとおり (判定者の判定ではなく、開発の実行が揃えた証拠の一覧)。

| 完了条件 | 充足 | 証拠と足りないもの |
|---|---|---|
| OS・runtime・harness・model・policy・依存・受け入れ条件の変更ごとに再検証の範囲と責任者を定める | 充足 (手順) | [再検証のマトリクス](#再検証のマトリクス) |
| 使い捨て環境で進行中の実行停止と資格失効を演習し、無効な証拠で公開が再開しない | 一部 | 使い捨て環境の実 Docker の試験 (`ops-stop`・`ops-stop-two-process`・`ops-revoke`、架空 token) は合格。無効な証拠での公開の拒否は [`recovery-test.sh`](../../tests/assurance/recovery-test.sh) の10件 (fixture)。実 GitHub での revoke (#230 では測っていない)、実モデル token、所有者の承認後の実環境での演習は未確認 |
| rollback 先 digest の検証と、利用先が別途担うデータ復旧・復元試験・復旧目標を記録する | 一部 | digest の検証は aidd-autopilot の `verify-images` と `ops-verify-images.test.ts`。aidd の fixture では未試験。データ復旧・復元試験・RPO/RTO は記録の欄だけを用意し、値は利用先が記入する |
| 監査記録の秘密除外・閲覧権・保持期間・削除と例外の期限を定める | 充足 (手順) | [監査記録](#監査記録) と [期限付き例外](#期限付き例外) の節、`controller prune --older-than`。保持期間の数値は導入先の所有者が定める |

## 限界と未確認

- aidd-autopilot 側の運用コマンド (`controller stop`・`resume`・`verify-images`・`prune`) と演習は `chun-mura/aidd-autopilot#10` にある。記録は同 PR の `docs/verification/2026-11-28-assurance-operations-drill.md`
- 実環境 (実 GitHub・実モデル token) での緊急停止・資格失効・rollback の演習は、未実施 (未確認)。使い捨て環境の実 Docker の試験は合格
- 停止と公開の競合: marker の確認と publish 段階の起動の間に停止が来ると、branch が remote に残ることがある。停止の出力の `runs[].branch` で確かめて削除する。resume と停止の marker の書き直しの間にも、最大で待ち間隔ぶんの dispatch の窓がある (停止中に別のプロセスが resume した場合だけ)
- `check_run_record.py` は rolled-back image digest を検出しない。rollback 先の digest の確認は aidd-autopilot の `verify-images` に依存する
- GitHub の attestation の削除の可否 (未確認)。Actions の artifact の保持期間の実際の挙動 (未確認)
- 利用先のデータ復旧の RPO/RTO と復元試験は、aidd の範囲外 (利用先が担う)
- 本文の保持期間の数値・RPO/RTO は、確定していない (導入先の所有者が定める)
