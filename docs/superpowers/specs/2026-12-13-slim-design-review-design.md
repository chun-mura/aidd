# design-review を縮め、効果の無い agent を外す

- 日付: 2026-12-13
- 状態: 承認済み (2026-12-13)

## 意図と理由

aidd の保守の手間を減らす。公式ツール・外部ツールで代わりが利き、守りを弱めずに外せるものは外す。利用者はほぼ持ち主1人で、チームにはベータとして公開している。破壊的変更は許容する (持ち主の判断)。

最初は hook 2本の削除も検討した (保守の重さの 43% が `tool-reminder.sh` とその契約テスト)。公式の仕組みで置き換えた場合のリスクを確かめた結果、持ち主は受け入れないと判断した (下の「hook を残す理由」)。そのため、今回の範囲は design-review 系と issue の整理に絞る。

## 目標・非目標・やってはいけないこと

目標:

1. design-review を、メインが観点の一覧で直接レビューする形に縮める。agent は `refuter` と `source-verifier` だけ残し、`reviewer`・`security-reviewer`・`design-arbiter` を削除する
2. open の issue (#371〜#383) をすべて close する

非目標:

- hook (`tool-reminder.sh`・`write-guard.sh`) とその契約テスト・ガイドの変更
- design-doc・issue-implement・test-perspectives・adr・adr-recall・issue-split・issue-priority の中身の見直し (消す agent への参照の付け替えだけ行う)
- estimate-workload への変更
- 新しい機能の追加

やってはいけないこと:

- `aidd:refuter` を消すこと。持ち主のグローバルの CLAUDE.md が「レビューの指摘は aidd:refuter で反証する」と定めている
- 外部の記述の検証を、検索結果の要約だけで済ませる形にすること (下の計測を参照)
- 守りを弱めること (hook の判定を減らす・緩める変更を、この作業に混ぜない)

## 根拠

### design-review の計測 (2026-12-13、1回だけ)

架空の設計書 (249 行) に、セキュリティの欠陥3つと外部の記述の誤り2つを仕込んだ。今の design-review (`--verify-sources`、A) と、Opus に観点の一覧と refuter だけを渡したもの (B) を、3回ずつ比べた。計測用のコードは aidd に入れていない。

| | 検出 (5 項目中) | 節をまたぐ欠陥 (参考、3 中) | 誤った外部の記述を high で出した回数 | 費用の平均 |
|---|---|---|---|---|
| A | 5 / 5 / 5 | 3 / 3 / 3 | 0 / 3 | $2.23 |
| B | 5 / 5 / 5 | 3 / 3 / 3 | 3 / 3 | $0.86 |

- 欠陥を見つける力は同じ。費用は A が約 2.6 倍
- B は3回とも「Lambda の上限は15分」という古い情報で、誤った high を出した。AWS の公式ドキュメントの現在の記載は 1,800 秒 (30 分) である。A では、公式ページの本文を読んだ source-verifier と arbiter が取り下げた。B は検索結果の要約しか見ていなかった (計測のプロンプトでサブエージェントを refuter に限っていたため、ページを取れなかった)
- 以前の計測 (2026-11-07・11-22) でも、構造・データ・エラーの観点では素の Opus と同じ結果だった

### hook を残す理由 (2026-12-13 に公式ドキュメントで確認、持ち主の判断)

公式の仕組みで置き換えた場合、次のリスクが残る。持ち主はすべて受け入れないと判断した。

- 作業を失う git 操作: auto mode は force push・`reset --hard`・`clean -fd`・`stash drop` などを既定で止めるが、auto mode を使わない実行では止まらない。permissions の deny / ask は `sh -c '…'`・`git -C <dir>`・`git -c …` の中までは見ない (公式自身が「セキュリティの境界ではない」と書いている)
- 指名しないステージ (`git add -A`・`git add .`・`git commit -a`) は auto mode の既定の一覧に無い
- ホームのパスを含むコミットを止める公式の機能は無く、手元では止まらなくなる
- 公式は「必ず守らせたい規則は hook にする」と推奨している

## 受容するリスク

- design-review は agent が並ぶ形をやめるので、観点ごとに別の文脈で読むことはしなくなる。計測では検出に差が出なかった (対象は 249 行の設計書1本。もっと長い設計書では確かめていない)

## 検討した案

| 案 | 内容 | 判断 |
|---|---|---|
| A. hook を削除し、design-review 系も縮める | 保守の重さの大半を外せる | 守りが弱まるリスクを持ち主が受け入れなかった |
| B. design-review 系だけ縮める (採用) | hook は残す | 守りを弱めずに、効果を測れなかった部分 (agent の並列) を外せる |
| C. aidd をアーカイブする | superpowers と公式ツールだけで運用する | 保守はゼロになるが、守りもチームに配る手段もなくなる |

design-doc は残す (持ち主の判断)。`superpowers:brainstorming` は人への質問と承認を前提に進むので、GitHub Actions のラベルから `claude -p` で issue-implement を動かす経路 (`docs/guides/project-setup.md`) では答える人がいない。design-doc はこの経路のために model-invocable にした skill で (#196)、規模の判定と `docs/design/` への配置も担っている。

design-review の形の候補: (1) 縮めて refuter と source-verifier を残す (採用)、(2) 縮めて refuter だけを残し、ページの本文を読むことはメインへの指示にする、(3) 今のまま。計測で正しさの差が出たのはページの本文を読んだかどうかで、その役目を担った agent を残すのが確実なため (1) を選んだ (持ち主の判断)。

## 決まっていること

### 削除するもの

- `agents/reviewer.md`・`agents/security-reviewer.md`・`agents/design-arbiter.md`

### design-review の新しい形

- メインが対象を全文読み、観点の一覧で直接レビューする。観点は今の Agent 1〜3 の観点 (構造・データとエラー・実用性) と、セキュリティ (信頼境界と機微情報の保存を STRIDE で見る、今の security-reviewer の観点)
- `.aidd/design-perspectives.md` があれば、その観点を足す (今の Agent 4 と同じ。ファイルの扱いは変えない)
- 外部のサービス・API・ライブラリについての記述があれば、既定で `aidd:source-verifier` を起動し、公式の情報源の本文と照らす。`--verify-sources` のフラグはなくす (計測で正しさの差が出たのがここで、フラグを付けたときだけ動く形では既定の挙動が直らないため。作る人の判断として決めた)
- high / mid は `aidd:refuter` で反証する
- 外部の事実に基づく指摘は、source-verifier の判定に従う。source-verifier が公式の情報源の原文を引用して「設計書の記述は正しい」とした場合、その記述を誤りとする指摘は取り下げる (取り下げた理由と引用を報告に残す)。refuter にも source-verifier の結果を渡す。計測では、メインと reviewer が「Lambda の上限は15分」と誤り、refuter も一般知識でそれを支持した。正しい判定に戻したのは、source-verifier の引用を見た arbiter だった。arbiter を外すので、この食い違いの扱いだけをメインの規則として残す
- 残すもの: フラグ (`--review-delta`・`--security` / `--no-security`)、棄却済みの指摘 (`.aidd/review-dismissed.md`)、「再レビューの止めどき」、実装後の `/security-review` の推奨
- 外すもの: 並列の dispatch、対象の大きさによる分割、`--depth`、arbiter の裁定

### 消す agent を参照している箇所

- issue-implement・design-doc などで、消す agent (`aidd:reviewer`・security-reviewer・arbiter) の名前を挙げている箇所は、規則の意味を変えずに書き直す。例: 「設計レーンで design-review の security-reviewer が見たのは設計書であり」→「design-review のセキュリティ観点が見たのは設計書であり」 (作る人の判断として決めた)
- design-review の Agent 番号 (Agent 1〜6) を参照している箇所 (design-doc の「6観点」、`templates/design-perspectives.md.template` など) は、新しい観点の一覧に合わせて直す

### テストと CI

- `tests/command-contract-test.sh` は、消したファイルの検査を外し、新しい design-review の核となる文言に付け替える
- `tests/redundancy-contract-test.sh` に、消した 3 つの agent が戻っていないことの検査を足す。Agent 4 / Agent 6 に依存する検査は新しい形に合わせて直す

### 完了の確かめ方

- 実装後、計測と同じ架空の設計書 (git に入れない `.superpowers/eval-2026-12-13/` に保管。答えの E3 (Lambda) は誤りだったので外して採点する) で新しい design-review を3回動かす。合格の条件は次の2つ
  - 3回とも、Lambda の上限 (30 分) を誤りとする high / mid を最終報告に残さない
  - 3回とも、仕込んだ5項目 (セキュリティ3・外部の記述2) をすべて検出する
- 実行は費用がかかるので、動かす前に持ち主の承認を取る。計測用のコードと答えは aidd に入れない

### 文書

- README のインデックス、`.claude/CLAUDE.md` (aidd)、ワークスペースの `CLAUDE.md` (リポジトリの外) を新しい構成に合わせる
- CHANGELOG に記録し、`plugin.json` の version を上げる (破壊的変更)

### issue

- #375〜#383 を close する (2026-12-13 に作業を止め、アーカイブ済み)
- #371〜#374 も close する (持ち主の判断)。#372 (Ubuntu 26.04 で sandbox が動かない) はガイドで 24.04 に固定済みで、必要になったら起票し直す

## 作る人に任せること

- PR の分け方。単独でマージでき、CI が通ること
- version の番号の付け方 (0.x の範囲)
- design-review の SKILL.md の文面。上の「新しい形」を満たし、今より短くする
- 契約テストで固定する文言の選び方 (短い核の語句で固定する、という既存の方針に従う)
