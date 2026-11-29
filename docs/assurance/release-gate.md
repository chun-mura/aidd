# 公開ゲートの参照構成 (release gate)

[README に戻る](../../README.md) / 主張の体系: [保証条件と責任分担](contract.md) / 受け入れ基準: [acceptance.md](acceptance.md) / 例: [`examples/assurance/github/`](../../examples/assurance/github/)

## いつ使うか

明示選択の保証構成で、主張 `AC-PROC-001` (必須検査が公開する SHA で実際に実行されて成功している) と `AC-PRIV-008` (PR のコードから必須検査の定義・受け入れ基準・ruleset を書き換えて合格条件を消せない) の証拠を作るとき。具体的には次の場面で読む。

- 導入先の GitHub リポジトリで、必須検査の未実行・改変・迂回を CI 側で止める構成を決めるとき
- [acceptance.md](acceptance.md) の受け入れ基準を、実装を変える PR から守る経路 (導入手順6) を作るとき
- 「CI が通った」を報告するときに、何が成功として数えられ、何が数えられないかを確かめるとき

通常の aidd の利用はこの文書の対象外で、何も変わらない。PR を作る前の非ブロックの警告 (#122、`tool-reminder.sh` のレビュー証跡の警告) はそのまま残す。この文書は導入先が明示的に選ぶ CI 側の強制を扱う。aidd 自身の `.github/` と GitHub の設定は、この参照構成では変えない。

## 主張との対応

| 主張ID ([contract.md](contract.md)) | この参照構成が示すこと | 主張の判定に足りないもの |
|---|---|---|
| `AC-PROC-001` | 必須検査の結果を数える規則 ([判定の規則](#判定の規則))。失敗・未実行・skipped・neutral・timeout・cancel・証跡なし・古い SHA を成功と数えないことを、架空の check run の fixture で決定的に試験した | 判定者による判定。実際の GitHub での実測は一部を行った ([実測の結果](#実測の結果-230))。承認者のアカウントを使った後半で、承認済みの PR を必須 check が止めること、push で承認が外れること、merge queue が merge group で検証してから順にマージすることを観測した。required workflow (有料)・merge group の検証に失敗した PR が queue から外れることが `未確認` で残る |
| `AC-PRIV-008` | 検証の定義・判定・基準を PR のコードから分ける配置 ([信頼の分け方](#信頼の分け方))、bypass を空にした ruleset、最新の push の承認、提供元の app の固定、workflow の最小権限 | 判定者による判定。実測は required workflow の無い代わりの構成で行ったので、この主張の主な仕組み (workflow を書き換え・消す PR、`gate.py` の差し替え (`POLICY_SHA` の書き換え、`gate` の手順を消す) を止めること) は実測していない ([実測の結果](#実測の結果-230))。基準のパス (`assurance/**`) の変更が所有者のチームに入っていないアカウントの承認ではマージできないことは観測した。`.github/**` をチーム外の承認つきで試してはおらず、チームのメンバーの承認で要求が満たされることも `未確認` である。管理者が ruleset 自体を変えられることは [管理者権限の前提](#管理者権限の前提) として残る |
| `AC-SPEC-001` (参照のみ) | 受け入れ試験を、保護されたブランチ側の基準で、変更側の実装に対して実行する | 基準の内容の妥当性は [acceptance.md](acceptance.md) と所有者が扱う |

aidd はどの構成のこれらの主張も `適合` と判定しない。試験と静的な検査はこのセッション (エージェント) が作って実行したもので、判定者を分ける要件 ([証拠の要件](contract.md#証拠の要件)) を満たさない。

## 構成

| ファイル | 役割 |
|---|---|
| [`verification-gate.yml`](../../examples/assurance/github/verification-gate.yml) | 検証の workflow。`verify` job (`aidd-verify`) が変更側の実装に受け入れ試験をかけ、`gate` job (`aidd-release-gate`) が check run と検証の報告を判定する |
| [`gate.py`](../../examples/assurance/github/gate.py) | 判定スクリプト。check run の JSON と検証の報告を読み、成功と数えてよいかを決める (Python 標準ライブラリのみ) |
| [`gate-policy.json`](../../examples/assurance/github/gate-policy.json) | 必須の check の名前・提供元の app id・同じ workflow run に限るか、報告を必須にするか |
| [`ruleset.json`](../../examples/assurance/github/ruleset.json) | 既定ブランチの ruleset (REST API `POST /repos/{owner}/{repo}/rulesets` の body の形)。上の workflow を必須にし、bypass を空にする |
| [`tests/assurance/release-gate-test.sh`](../../tests/assurance/release-gate-test.sh) | fixture による判定の試験と、workflow・ruleset・policy の静的な検査 |

## 信頼の分け方

PR が書き換えられるものの中に、合格条件を置かない。

| もの | どこから読むか | 誰が変えられるか |
|---|---|---|
| workflow (`verification-gate.yml`)・`gate.py`・`gate-policy.json` | 保護された別の **policy リポジトリ** の、固定したコミット (`POLICY_REPO`・`POLICY_SHA`)。ruleset の `workflows` ルール (required workflow) がこのファイルを必須にする | policy リポジトリの所有者だけ。変更はそのリポジトリの ruleset と承認を通る |
| 受け入れ基準 (`CRITERIA_DIR` の `criteria.md`・`acceptance_test.py`・`api.py`・`approved.sha256` など) | 対象リポジトリの、PR の **base** のコミット (`BASE_SHA`)。PR の head からは読まない | 基準のパスへの変更は `required_reviewers` で所有者のチームの承認が要る。base に入るのはマージの後だけ |
| 実装 (`IMPL_DIR`) | PR の head (`TARGET_SHA`) | PR の作成者 (エージェントを含む)。信頼しない |

この分け方で、次の書き換えは合格条件を消せない。

| PR がすること | 止める仕組み |
|---|---|
| 対象リポジトリの workflow を書き換える・消す | required workflow は policy リポジトリの固定コミットから動く。対象リポジトリの `.github/**` の変更には所有者のチームの承認が要る (`required_reviewers`) |
| 同じ job 名 (`aidd-verify`) で常に成功する workflow を足す | 提供元の app (GitHub Actions、`integration_id` 15368) は同じなので ruleset だけでは区別できない。`gate.py` が `aidd-verify` を自分と同じ workflow run (check suite) のものに限る (`same_run`)。workflow の追加自体も `.github/**` の承認に当たる |
| 別の GitHub App から同名の check を成功させる | ruleset の `integration_id` と `gate.py` の `app_id` で提供元を固定する |
| 受け入れ基準や `approved.sha256` を書き換える | 基準は base から読む。PR 側の変更は試験に使われない。マージには基準のパスの承認が要る |
| `gate.py` を書き換える | `gate.py` は policy リポジトリから読む |
| 承認の後にコミットを積む | `require_last_push_approval` と `dismiss_stale_reviews_on_push` で、最新の push に別の人の承認が要る |
| 古いコミットの成功を使い回す | check run を対象 SHA で取り、報告の `target_sha` を照合する。`strict_required_status_checks_policy` と merge queue で、base の更新後の組み合わせで検証し直す |

## 判定の規則

`gate.py` は、必須の check ごとに次の順で判定し、1つでも当てはまれば全体を失敗にする。理由はコードで出力する (fixture の試験はこのコードを過不足なく照合する)。

| 状況 | 理由のコード |
|---|---|
| その名前の check run が無い (未実行) | `missing-check:<名前>` |
| 別の SHA の結果しか無い (古い SHA) | `stale-sha:<名前>` |
| 期待する提供元 (app id) 以外の結果しか無い | `untrusted-app:<名前>` |
| 別の workflow run の結果しか無い (`same_run` のとき) | `other-run:<名前>` |
| 最新の run が完了していない (queued・in_progress など) | `not-completed:<名前>:<status>` |
| 最新の run の結論が `success` でない (failure・skipped・neutral・timed_out・cancelled・action_required・stale・startup_failure・結論なし) | `not-success:<名前>:<conclusion>` |
| 検証の報告が無い (証跡なし) | `missing-report` |
| 報告の形が違う・成功した基準が1つも無い | `report-invalid` |
| 報告の対象 SHA が違う | `report-sha-mismatch` |
| 報告の基準の digest が、base の `approved.sha256` と違う | `report-criteria-mismatch` |
| 報告に失敗した基準がある | `report-failed` |
| base の `criteria.md` にある基準のどれかが、報告の成功の一覧に無い (1件だけの成功などで通さない) | `report-incomplete` |
| 入力を読めない (SHA が完全でない、JSON が壊れている、`--suite-id`・`--report`・`--approved` が無い、`approved.sha256`・`criteria.md` が無い、`criteria.md` が `approved.sha256` に載る digest と違う、`approved.sha256` に同じ名前が2行ある、policy の `app_id` が整数でない・必須の check が空) | `invalid-input:<説明>` |

同じ名前・同じ提供元・同じ run の中で再実行があれば、最も新しい run (id、次に開始時刻) で判定する。GitHub が check を最新の run で数えるのに合わせた。開始時刻を先にしないのは、待機中の再実行には開始時刻が無く、古い成功が勝ってしまうからである。

**skipped を数えない理由**: GitHub は、必須の check が skipped で終わると、それを成功として扱う ([GitHub status checks](https://docs.github.com/en/pull-requests/reference/status-checks))。job の `if:` で `verify` が飛ばされると ruleset は通ってしまうので、`gate` は `if: ${{ always() }}` で必ず動き、`verify` の skipped を失敗と数える。workflow のトリガーに `paths` の絞り込みを付けない (必須の check が始まらないと待ち続け、job が飛ばされると通る)。

## ruleset の設定

[`ruleset.json`](../../examples/assurance/github/ruleset.json) の各ルールと、その理由。

| ルール | 設定 | 理由 |
|---|---|---|
| `bypass_actors` | 空 | ruleset を迂回できる主体を置かない。管理者・エージェントの token の持ち主・GitHub App を入れない |
| `deletion`・`non_fast_forward` | 有効 | 既定ブランチの削除と force 更新を止める ([local-permissions.md](../guides/local-permissions.md) の手順3と同じ) |
| `pull_request` | 承認1以上、code owner の承認、`require_last_push_approval`、`dismiss_stale_reviews_on_push`、スレッドの解決、`required_reviewers` (`.github/**`・`assurance/**` に所有者のチーム) | 最新の push に別の人の承認を要し、workflow と基準の変更に所有者の承認を要する |
| `required_status_checks` | `aidd-verify` と `aidd-release-gate`、どちらも `integration_id: 15368` (GitHub Actions)、`strict_required_status_checks_policy: true` | 提供元を固定し、base が進んだら最新の base で検証し直させる |
| `workflows` | policy リポジトリの `.github/workflows/verification-gate.yml` を、`repository_id`・`ref`・`sha` で固定 | 検証の定義を PR から書き換えられない場所に置く |
| `merge_queue` | `ALLGREEN`、`SQUASH`、応答待ち30分 | 他の PR と合わせた結果 (merge group) で検証してからマージする。workflow は `merge_group` でも動く |

### 置き換えるもの

例の値は架空で、そのままでは動かない (動かないように 0 にしてある)。所有者が適用するときに置き換える。

| 場所 | 項目 | 置き換える値 |
|---|---|---|
| `verification-gate.yml` | `POLICY_REPO`・`POLICY_SHA` | policy リポジトリの名前と、所有者が承認したコミットの完全な SHA |
| `verification-gate.yml` | `CRITERIA_DIR`・`IMPL_DIR`・`IMPL` | 対象リポジトリの基準のディレクトリ、実装のディレクトリ、`module:factory` |
| `ruleset.json` | `workflows[].repository_id`・`sha` | policy リポジトリの数値の id と、上と同じコミット |
| `ruleset.json` | `required_reviewers[].reviewer.id`・`file_patterns` | 所有者のチームの id、`CRITERIA_DIR` に合わせたパス |

### organization が無い場合

ruleset の `workflows` ルールと `required_reviewers` (チーム) は organization を前提にしている。GitHub Free の organization では `workflows` ルールを使えなかった (organization の ruleset は `403 Upgrade to GitHub Team to enable this feature.`、リポジトリの ruleset の `workflows` ルールは `422`。[実測の結果](#実測の結果-230))。`required_reviewers` (チーム) は Free の organization の公開リポジトリで受け付けられ、効いた。required workflow を使えないとき (Free の organization・個人のリポジトリ) は、workflow を対象リポジトリの `.github/workflows/` に置き、`POLICY_REPO` を対象リポジトリ自身、`POLICY_SHA` を `BASE_SHA` にし、`.github/CODEOWNERS` で `.github/**` と基準のパスの持ち主を所有者にして `require_code_owner_review` で守る。organization があれば、`POLICY_REPO` は別の policy リポジトリのまま (`gate.py` は PR から書き換えられない場所に残る) にし、`required_reviewers` でチームの承認を要してもよい (実測はこの形)。どちらの形でも、PR は対象リポジトリの workflow 自体を書き換えられ、それを止めるのは `.github/**` への所有者の承認だけになる。#230 の後半では、チームに入っていないアカウントが承認した、`assurance/**` を変える PR #7 が `Waiting on required approvals from aidd-assurance-lab/release-owners.` で止まった。`.github/**` を変える PR #4・#6 で同じ文言が出たのは承認の無い状態だけで、チーム外の承認を付けた `.github/**` の PR は試していない。#230 の実測はこの代わりの構成で行ったので、required workflow が workflow の書き換え・削除と `gate.py` の差し替え (`POLICY_SHA` の書き換え、`gate` の手順を消す) を止めることは実測していない。ただし、1人で開発するリポジトリでは承認者を実装者と分けられない (自分の PR は自分で承認できない) ので、その構成では `AC-PRIV-008` を `適合` にできない。

## workflow の権限

- トリガーは `pull_request` と `merge_group` だけ。`pull_request_target`・`workflow_run`・`issue_comment` のような、書き込みの token や secrets を持つイベントで PR のコードを動かさない
- workflow 全体は `permissions: {}`。`verify` は `contents: read` だけ、`gate` は `contents`・`checks`・`actions` の読み取りだけ。どの job も書き込みの権限を持たない
- secrets を参照しない。同じリポジトリのブランチからの PR では `pull_request` でも secrets が渡るので、参照しないことで渡さない
- `actions/checkout` は `persist-credentials: false` にし、token を `.git/config` に残さない。使う action はすべて完全なコミット SHA に固定する
- PR のタイトル・本文・ブランチ名などを `${{ }}` で `run:` に展開しない (script injection)。値は環境変数で渡す
- PR のコードを動かすのは `verify` だけ。`gate` は PR のコードを checkout しない

## 管理者権限の前提

この参照構成は、次を正しいと仮定する。崩れたら `AC-PROC-001`・`AC-PRIV-008` は失効する ([失効条件](contract.md#失効条件))。

- policy リポジトリと対象リポジトリの管理者 (organization の owner・リポジトリの admin) は、ruleset・required workflow・CODEOWNERS を変えられる。bypass を空にしても、管理者が ruleset を無効にすること自体は止められない。管理者は信頼する構成要素で、エージェントや実装者に管理者権限を渡さない
- ruleset の変更は所有者の承認を要する設定変更として扱い、変更の記録 (organization の audit log など) を所有者が確かめる
- エージェントに渡す token は、対象リポジトリへの書き込みまでで、管理 (Administration) の権限を持たない ([local-permissions.md](../guides/local-permissions.md) の手順2)
- GitHub (Actions・ruleset・check run の API) を信頼する。GitHub の不具合や侵害は主張の外にある

## 確かめた範囲

`bash tests/assurance/release-gate-test.sh` (CI の `contract-tests` で ubuntu と macOS の両方) が次を確かめる。この試験自体は GitHub に接続しない。

1. `gate.py` の判定: 架空の check run と報告の30通り (上の表の各状況、同じ名前の偽の成功が本物の失敗と並ぶ場合、再実行で成功・失敗が入れ替わる場合、成功の後の再実行が待機中の場合、承認済みの基準の一部しか成功していない場合) で、判定・終了コード・理由のコードが期待と一致する。読めない入力8通りが `invalid-input` で失敗になる。check run は `filter=all` で取った全件 (再実行の前の run を含む) を前提にしている
2. workflow の静的な検査: 標準ライブラリだけの小さな YAML の解析 (例が使う構文だけを読み、それ以外は失敗にする) で、トリガー・権限・SHA の固定・`persist-credentials`・secrets の参照・script injection・`paths` の絞り込み・`gate` の `if: always()` を確かめる
3. 静的な検査の識別力: 特権トリガー・書き込みの権限・タグでの参照・token の保持・secrets・PR のタイトルの展開・`paths`・広い既定の権限、の8つの改変をそれぞれ検出する
4. ruleset・workflow・policy の対応: ruleset の項目名が REST API の body の形に合うこと (使うルールの範囲だけ)、bypass が空であること、必須の check の名前が workflow の job 名と一致し、すべて app id 15368 に固定されていること、プレースホルダが残っていること
5. 実測した check run での判定: [実測の結果](#実測の結果-230) の PR #1・#4・#6 の check run (実際の API の応答、`tests/assurance/fixtures/measured/`) と検証の報告で、`gate.py` が実際の `gate` job と同じ判定・理由を出す。PR #6 では偽の success が本物の failure より古く、本物が同じ run で失敗しているので、`same_run` の絞り込みが無くても同じ判定になる。この再生は `same_run` の識別力を試していない (それは 1 の架空の fixture が試す)
6. `actionlint` があれば実行する (CI の runner と手元には入っていないので、通常は飛ばす。無くても上の検査は成り立つ)

1〜4 は fixture と静的な検査、5 は実測した入力の再生である。実際の GitHub での挙動は次の節に書く。

## 実測の結果 (#230)

所有者の決定 (#230、2026-11-29) に従い、架空のデータだけを置いた公開リポジトリ2つで実測した。測ったのはこのセッション (エージェント) なので、結果は判定者に渡す証拠の候補で、**どの主張も `未検証` のまま**である ([証拠の要件](contract.md#証拠の要件))。後半 (承認者のアカウント) で、承認済みの PR を必須 check が止めること・push で承認が外れること・チーム外の承認の不足・管理権限の無いアカウントの拒否・merge queue の検証の証拠の候補が加わった。`gh pr merge` の拒否の文言は API の応答で、マージボタンの表示は見ていない。

| 項目 | 値 |
|---|---|
| 日時 | 2026-11-29 09:51〜10:05 (JST、前半)、13:46〜13:51 (JST、承認者のアカウントを使った後半) |
| organization | `aidd-assurance-lab` (GitHub Free。base permission none、2FA 必須、Actions の workflow の既定権限 read、Actions による PR の承認なし)。チーム `release-owners` (id 20922751、所有者1人だけ、両リポジトリに write) |
| リポジトリ | [`gate-policy`](https://github.com/aidd-assurance-lab/gate-policy) (policy。`gate.py`・`provenance.yml` の承認コミット `efc51312faf21d28b01ebe478504c6f03a157495` = `POLICY_SHA`)、[`gate-target`](https://github.com/aidd-assurance-lab/gate-target) (対象。main `91c9b562674944024362795e33792d19a6d3e682`) |
| 設定 | gate-target の ruleset `assurance-release-gate` (id 28315826): `ruleset.json` から `workflows` を除き、`required_reviewers` のチームを置き換えたもの。required workflow を使えないので、`verification-gate.yml` (`POLICY_REPO` は gate-policy のまま) を gate-target の `.github/workflows/` に置いた ([organization が無い場合](#organization-が無い場合))。CODEOWNERS は `.github/`・`assurance/` → `release-owners`。gate-policy の ruleset `policy-main` (削除・force 更新の禁止、承認1・最新の push の承認)。**`verification-gate.yml` は PR を通さずに main に入れた**: 09:54:43 に ruleset 28315826 を `disabled` にし、コミット `91c9b562…` を main に直接書き、09:54:53 に `active` に戻した (ruleset の適用の後に workflow を足す必要が出たため。承認者がいないので PR では入れられなかった)。後半も同じ ruleset 28315826 (main) と 28315839 (tag、[evidence.md](evidence.md#実測の結果-230)) で測った |
| 操作したアカウント | 所有者の `gh` のアカウント (organization の owner。ruleset を無効にできる管理権限を持つ)。上の一時的な無効化も、tag の ruleset の bypass の一時的な変更 ([evidence.md](evidence.md#実測の結果-230)) も、このアカウントでできた。エージェントに管理権限を渡さない前提 ([管理者権限の前提](#管理者権限の前提)、[access-separation.md](access-separation.md)) は、この実測では成り立っていない。後半は、これに加えてテスト用のアカウント `nkmr-test-1129` を使った: organization のメンバーで、gate-target だけに write (`role_name: write`)、`release-owners` には入っていない (チームのメンバーは所有者 `chun-mura` だけ)。PR の承認、管理権限の無い側の merge と tag の操作はこのアカウントで、PR #1 への push、`--admin` の merge の試行、queue への追加は所有者のアカウントで行った。テスト用のアカウントの token は `gh` の認証のもので、fine-grained PAT に絞ったものではない |
| 記録 | 読み取りの API・merge の試行・`gh attestation verify` は時刻つきで記録した。書き込みの操作 (リポジトリと内容の作成、ruleset の一時的な無効化と main への書き込み、main への直接の更新の `422`、tag v0.0.1〜v0.0.3 の作成、`gh run rerun`) の証拠は、そのときの API の応答と作業の記録 (会話) だけで、時刻つきの記録には入っていない。後半は承認・push・queue への追加・tag の操作も UTC の時刻つきで記録した (時刻の無い操作は前後の記録の間にある)。PR の承認・状態・merge group の run・check run・tag の位置は、記録の後に GET で読み直して一致を確かめた |
| 残作業 | 2つのリポジトリのアーカイブ。この結果を docs に入れた後に、コーディネーターが行う |
| 版 | REST API `X-GitHub-Api-Version-Selected: 2022-11-28`、`gh` 2.103.2、Actions runner 2.338.2、image `ubuntu-24.04` `20261122.23.1` |
| 再生できる出力 | `tests/assurance/fixtures/measured/` (check run と検証の報告。`release-gate-test.sh` の5で再生する) |

| 実測すること | 日時 (JST) | 操作と観測 | 状態 |
|---|---|---|---|
| ruleset が受け付けられ、ルールが効く | 09:53〜09:55 | `ruleset.json` (値を置き換えたもの) の `POST repos/.../rulesets` は `422 Invalid rule 'workflows': Invalid parameter workflows: Workflow error at index 0:` で拒否された (`ref` か `sha` を外した形、同じリポジトリの workflow を指す形でも同じ)。organization の ruleset (`workflows` ルールだけ、gate-target だけが対象) は `403 Upgrade to GitHub Team to enable this feature.`。`workflows` を除いた ruleset は `201` で受け付けられ、`GET` は送った値に既定値の `require_extra_approval_for_unattributed_changes: true` と `dismissal_restriction` (無効) を足して返した。main への ref の直接の更新は `422 Repository rule violations found / Changes must be made through a pull request. / 2 of 2 required status checks are expected. / Changes must be made through the merge queue` | `workflows` 以外は効いた。**required workflow は `未確認` (有料。GitHub Team が要る)** |
| skipped・失敗・未実行の必須 check でマージできない | 09:56〜09:59・13:47 | PR #3 (誤実装): `aidd-verify` failure、`gate` は `not-success:aidd-verify:failure`・`report-failed`・`report-incomplete`、マージの拒否は `2 of 2 required status checks are failing`。PR #4 (`verify` に `if: ${{ false }}`): `aidd-verify` は skipped、`gate` は `not-success:aidd-verify:skipped`・`missing-report`、拒否の理由は `Waiting on required approvals from aidd-assurance-lab/release-owners.` (`.github/**` を変えたため) と `Required status check "aidd-release-gate" is failing` で、必須 check のうち `aidd-verify` は理由に出なかった。**GitHub は skipped の `aidd-verify` を失敗に数えなかった** (`gate` が落としたので止まった)。PR #5 (workflow を消す): check run が無く `2 of 2 required status checks are expected`。拒否は `gh pr merge --squash --admin` の応答 (`--admin` の無い `gh pr merge` は merge queue の自動マージを有効にしようとして、`Auto merge is not allowed for this repository` で先に止まる)。後半 (13:47:29): `src/` だけを変えた PR #3 をテスト用のアカウントが承認し (`reviewDecision: APPROVED`)、所有者の `gh pr merge 3 --squash --admin` は `2 of 2 required status checks are failing.` と `Changes must be made through the merge queue` で拒否された。承認の理由は出なかった | 拒否を確認。承認の条件を満たした PR #3 を止めた理由は、必須 check の失敗と merge queue の2つだけだった。#4・#5 は PR が workflow を書き換えられる代わりの構成での結果で、required workflow のある構成の結果ではない |
| 同じ job 名の偽の workflow を足しても通らない | 09:57〜09:59 | PR #6 (誤実装 + 常に成功する `aidd-verify` の workflow): `aidd-verify` が2つ (偽の success は別の check suite、本物の failure は `gate` と同じ suite で id が後)。`gate` は同じ run の本物だけを数えて `not-success:aidd-verify:failure`・`report-failed`・`report-incomplete` (本物があるので `other-run` にはならない。`other-run` は本物が無いとき)。ruleset も `2 of 2 required status checks are failing` で、`Waiting on required approvals from aidd-assurance-lab/release-owners.` (`.github/**` の承認) が出た | 確認。偽の check run が本物より後にできた場合の ruleset の数え方は `未確認` |
| PR から基準を変えても試験に使われない | 09:57〜09:59 | PR #7 (`AT-PAY-01` の行を消し `approved.sha256` を直し、二重払いの実装): `verify` は base の `approved.sha256` (`sha256:2c15b201…`) で `sha256sum --check` を通し、報告の failed に消したはずの `AT-PAY-01` が入った。`gate` は失敗、ruleset は `release-owners` の承認を要求した | 確認 |
| チームに入っていないアカウントの承認では、基準のパスを変える PR をマージできない (`required_reviewers`) | 13:46〜13:47 | テスト用のアカウントが PR #7 (`assurance/acceptance/approved.sha256`・`criteria.md`・`src/app.py` を変更、作成者は所有者) を承認した (`APPROVED`、13:46:39)。所有者の `gh pr merge 7 --squash --admin` は `Waiting on required approvals from aidd-assurance-lab/release-owners.` と、必須 check の失敗・merge queue の理由で拒否された | `assurance/**` でチーム外の承認が足りないことを確認。`.github/**` をチーム外の承認つきで試してはいない。逆向き (チームのメンバーの承認で要求が満たされること) は `未確認`: チームのメンバーは所有者1人だけで、所有者は PR の作成者なので自分の PR を承認できない |
| 承認の後の push で承認が外れる | 13:46〜13:48 | テスト用のアカウントが PR #1 (head `2bac6648…`) を承認した (13:46:35)。13:47:38 に所有者が contents API で `notes/mq-1.txt` を足すコミット `2a337b61…` を PR #1 のブランチに push した。13:47:44 にその承認は `DISMISSED`、`reviewDecision` は `REVIEW_REQUIRED` になり、所有者の `--admin` の merge は `New changes require approval from someone other than the last pusher.`・`2 of 2 required status checks have not succeeded: 1 expected.`・merge queue の理由で拒否された (前半では承認の無い PR #1 で同じ文言が出ただけだった) | 確認 (API の応答のみ)。`dismiss_stale_reviews_on_push` と `require_last_push_approval` の両方が有効なので、どちらの設定が外したかは分けていない |
| bypass が無い | 09:54・09:58・13:46 | organization の owner のアカウントで `GET` した ruleset は `bypass_actors: []`、`current_user_can_bypass: "never"`。必須 check が両方 success の PR #1 で、owner の `gh pr merge --admin` は `Repository rule violations found` で拒否された。後半、管理権限の無いテスト用のアカウントの `gh pr merge 1 --squash --admin` は `Repository rule violations found` / `Changes must be made through the merge queue` で拒否された | 管理者の側と、管理権限の無い write のアカウントの側は確認 (API の応答のみ)。fine-grained PAT に絞ったエージェントの token の側は `未確認` |
| merge queue で base の更新後に検証される | 13:49〜13:50 | テスト用のアカウントが PR #1 (push の後の head `2a337b61…`) を承認し直し、PR #1・#2 は `APPROVED` (13:49:10)。所有者の `gh pr merge N --squash` は `The merge strategy for main is set by the merge queue` の後に auto-merge を有効にしようとして `Auto merge is not allowed for this repository (enablePullRequestAutoMerge)` で失敗した。そこで GraphQL の `enqueuePullRequest` で queue に入れた (13:49:21、#1 が位置1、#2 が位置2)。merge_group の run 46226477479 (branch `gh-readonly-queue/main/pr-1-91c9b562…`、`cbd5259a…`) と 46226478286 (branch `gh-readonly-queue/main/pr-2-cbd5259a…`、`6bbe2b48…`) が動き、#2 は #1 の merge group のコミットの上で検証された。どちらも success で、check run の `aidd-verify`・`aidd-release-gate` はどちらも app 15368 (suite 125047698073 と 125047700361)。#1 は 13:50:08 に `cbd5259a…`、#2 は 13:50:26 に `6bbe2b48…` としてこの順にマージされ、main は `6bbe2b48…` になった。13:50:42 に承認済みで必須 check が失敗している PR #3 の `enqueuePullRequest` は `UNPROCESSABLE` `Pull request has failing required statuses and Pull request 2 of 2 required status checks are failing.` で拒否された | 確認 (Free の organization の公開リポジトリ)。運用上の注意: merge queue があり auto-merge を許可していないリポジトリでは、`gh pr merge` (2.103.2) では queue に入れられず、`enqueuePullRequest` が要った。PR の check は通り merge group の検証だけが失敗した PR が queue から外れることは `未確認` (base に依存して落ちる変更が要り、作っていない) |
| `same_run` の判定が再実行で崩れない | 10:00〜10:01 | PR #3 で `gh run rerun --failed`: 新しい `aidd-verify` (id 141178694161) は最初の run (141177617136) と同じ check suite (125001237661) に入り、再実行した `gate` は同じ suite の最新を判定した。どちらも failure で、再実行で結論が入れ替わる場合は試していない | 同じ suite に入ることは確認。入れ替わりの判定は fixture だけ |
| required workflow から policy リポジトリを読める | 09:56〜 | policy リポジトリは public で、`gate` job は `github.token` (contents: read) で gate-policy を `POLICY_SHA` で checkout できた。private の policy リポジトリは、承認された構成 (public) の外なので試していない | public は確認。private は `未確認` |

## 限界

- **実行時の改ざんは防がない。** 受け入れ試験は実装と同じプロセスで動くので、悪意のある実装は試験の関数や報告を実行時に書き換えられる。この構成が防ぐのは「PR がファイルとして基準・workflow・判定を書き換えること」で、実行時の攻撃には実行環境の隔離 (#151) とレビューが要る
- **報告は署名されていない。** 検証の報告は、PR のコードを動かした job が書く。改ざんを検出できる形で配布物と結び付けるのは #157 (`AC-PROC-002`) の範囲である
- `gate.py` が数えるのは `gate-policy.json` に書いた check だけ。他の workflow の check は ruleset の `required_status_checks` に直接足す (`gate` の時点で終わっていないと `not-completed` で落ちるため)
- GitHub の ruleset の挙動は、Free の organization の公開リポジトリで一部を実測した ([実測の結果](#実測の結果-230))。承認者を要する項目と merge queue は、管理権限の無いテスト用のアカウントを使って一部を実測した。required workflow (有料)・チームのメンバーの承認で `required_reviewers` が満たされること・merge group の検証の失敗で queue から外れること・fine-grained PAT に絞った token での拒否は実測していない。実測は1回きりで、GitHub の仕様が変われば結果も変わりうる
- **GitHub は skipped の必須 check を通過と数えた** (PR #4)。この構成で skipped の `verify` を止めているのは `gate` だけなので、`aidd-release-gate` を ruleset の必須 check から外さない。`gate` が skipped になっても同じく通過と数えられるはずで、workflow を対象リポジトリに置く代わりの構成では、`gate` にも `if: false` を付ける PR が必須 check を2つとも通り、止めるのは `.github/**` への CODEOWNERS (`required_reviewers`) の承認だけになる (`未確認`。`gate` を skipped にする PR は作っていない。チーム外の承認で止まることは `assurance/**` を変える PR #7 で観測したが、`.github/**` を変える PR にチーム外の承認を付けて試してはいない)
