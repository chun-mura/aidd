---
status: draft
---

# 公式のレビューツールを、個人のプランと Team / Enterprise の両方で使う (#275)

規模: 導入の手順の文書1つ (と README からのリンク)、aidd 自身への導入。aidd のコード・skill・雛形は変えない。外部 (GitHub Actions・Claude の組織の設定) との連携があるので、節ごとに要点を表で書く。

## 1. 背景と目的

#272 の目的は、所有者の決定 (2026-12-04) により「公式・広く使われているツールを使い、所有者が保守する範囲を最小にする」になった。この設計は、公式が想定している使い方のまま、個人のプラン (Pro / Max / Ultra) でも Team / Enterprise でも、PR に公式のレビューを付ける。マージの判定は、Team / Enterprise では Claude Approvals、個人のプランでは今の autonomous-review に任せる。aidd が持つのは、プランごとに何を入れるかを示す手順だけにする。

## 2. スコープ / やらないこと

やること:

- 導入の手順を `docs/guides/project-setup.md` に1節で書く (4章の表と、6章のうち利用者が知るべき注意)。README のガイドの索引から指す
- aidd 自身に、公式の手順 (`/install-github-app`) でレビューの workflow を入れ、PR で動くことを確かめる

やらないこと:

- aidd が workflow や Approvals のポリシーの雛形・写しを持つこと。workflow は Claude Code の `/install-github-app` (Quick setup) が作り、ポリシーは Claude Code に同梱の `claude-approvals` skill と公式の starter が作る。写しを持つと、公式の変更に追従する保守が生まれ、利用側のコピーには更新が届かないため
- 指摘を aidd が取り込む・変換する・判定に使うこと (ローカルでも PR でも)
- skill・hook・テストを変えること。手元で公式の `/code-review` を使えることは手順に書くだけにする (実行中のセッションの判断を変える知識ではなく、導入のときに人が読む情報のため。運用ルール5の対象外)
- autonomous-review の判定を変えること
- eval impl に残っている code-review の方式 (変換器、既製品の2ブロック、#314、#296) の扱い。別に決める
- 生成された workflow を aidd 向けに書き換えること (fork の除外や concurrency を足すなど)。書き換えると公式の生成物から離れ、保守が生まれるため。挙動は6章のとおり手順で知らせる

## 検討した案

| 論点 | 候補 | 後戻りの費用 | 複雑さ | 既存の構造との整合 | 採否 |
|---|---|---|---|---|---|
| PR のレビューの置き場 | (a) 公式の `/install-github-app` が作る workflow を使い、aidd は手順だけ | 小 (workflow のファイルを消すだけ) | 小 | 前例の雛形 (`templates/check-local-paths.yml.template`) とは違うが、前例は aidd 独自の検査で公式の生成手段が無い。今回は公式が生成する | **採る** |
| | (b) aidd が `templates/` に workflow の雛形を持つ | 小 | 中 (公式の例の写しを保守し、利用側に更新が届かない) | 雛形の前例には合う | 採らない (保守を最小にする目的に反する) |
| | (c) ローカルの `/code-review` を隔離して `claude -p` で動かす (#322) | 大 (変換器・許す一覧・版の固定) | 大 | 公式が想定していない使い方を包む | 採らない (#272 のコメントで閉じた) |
| | (d) aidd の plugin (hook・skill) から PR のレビューを動かす | 中 | 中 | plugin は PR のイベントで動く場所を持たない | 採らない |
| Approvals のポリシー | (a) aidd が雛形を持つ | 小 | 中 (公式の starter の写しを保守する) | 雛形の前例には合う | 採らない |
| | (b) 公式の starter と `claude-approvals` skill に任せ、手順だけを書く | 小 | 小 | 上の (a) と同じ考え方 | **採る** |

## 3. 構成と責務

| コンポーネント | 責務 (1つ) | 配置 |
|---|---|---|
| 導入の手順 | プランごとに、何を入れて何を判定の場にするか、その注意を示す | `docs/guides/project-setup.md` の新しい節 (利用側のプロジェクトを準備する既存の案内に合わせる)。README のガイドの表のこのファイルの行に、内容を1語足す |
| aidd 自身の導入 | 公式の生成物が実際の PR で動くことを確かめる | 所有者が aidd で `/install-github-app` を実行して作られる `.github/workflows/` のファイル (aidd は中身を編集しない) |

## 4. インターフェース (利用者から見た使い方)

| プラン | PR のレビュー | マージの判定 | 手元 |
|---|---|---|---|
| 個人 (Pro / Max / Ultra) | Claude Code で `/install-github-app` を実行し、レビューの workflow **だけ**を選ぶ (`@claude` のコメントで動く workflow は入れない。入れると、外部の人が書いた issue・PR の本文を、書き込み権限と秘密を持った job が読むことになり、この設計の範囲外の信頼境界になる)。Claude の GitHub App の導入と秘密の登録もこの手順が行う。認証は、push できるのが所有者 (と信頼する人) だけならサブスクリプションの長期トークン (`claude setup-token` と同じもの)、それ以外は使用量の上限を設けた API キーを選ぶ (6章「秘密の取り出し」) | 今の autonomous-review (PR 前に `/aidd:autonomous-review`) | 公式の `/code-review` (任意。判定に使わない) |
| Team / Enterprise、マネージドの Code Review を使う | 組織の Owner が Code Review を有効にし、Claude の GitHub App を入れる。Actions のレビューの workflow は入れない。既にあるリポジトリでは消す (二重のレビューになるため) | Claude Approvals。最初のポリシーは Claude に頼んで `claude-approvals` skill に作らせる (`mode: observe` で始める)。Approvals を enforce にし、GitHub の必須チェックにした**後で**、autonomous-review の PR 前の警告を止めてよい (`.claude/settings.json` の `env` に `AIDD_DISABLE_REVIEW_BEFORE_PR=1`。チームで共有される。置き場の説明は `docs/guides/hooks-operations.md`)。observe の間は autonomous-review を続ける。人の承認を残すかどうかは、ポリシーの `seats` で決まる。公式の starter は、Code Review が通っても1人の承認を求める。`seats: 0` などで人を外すと、PR の本文や差分で誘導された Code Review の結果だけでマージに至りうるので、外すなら受け入れるリスクとして所有者が決める (公式の approvals.md の注意)。Approvals を observe に戻す・必須チェックから外すときは、同じ変更で env の設定も消す | 同上 |
| Team / Enterprise、マネージドを使わない | 個人と同じ `/install-github-app`。認証は Claude Console の API キーを選ぶ (公式の推奨。OAuth トークンは作った人のサブスクリプションに結び付くため) | 今の autonomous-review (Approvals はマネージドの Code Review の結果を読むので組み合わせない) | 同上 |

## 5. データフロー

状態を持つのは GitHub と Claude 側だけで、aidd は何も保存しない。

1. PR の作成・push → GitHub Actions が生成された workflow を起動 → claude-code-action が公式の code-review プラグインで `/code-review` を動かす → 指摘を PR のインラインコメント、指摘が無ければ1件の要約コメントにする
2. Team / Enterprise でマネージドを使う場合: PR のイベント → Anthropic 側で Code Review が動き、check run と指摘を残す → Approvals がポリシーとその結果から check を出す
3. 個人のプラン: 判定は今までどおり、PR の前に手元で autonomous-review が行う

レビューの回数: 公式の動作では、Claude のコメントが既にある PR・下書き・閉じた PR はスキップされる。Actions のレビューは基本的に PR の最初の1回で、後から push した差分は見ない。ボットのコメントは最新の差分の評価ではない (手順に書く)。再レビューの公式の手段は未確認。

## 6. エラー処理

| 失敗・限界 | 何が起きるか / 対処 (手順に書く) |
|---|---|
| 秘密が無い・トークンの期限切れ | job が失敗し、Actions の画面で見える。トークンを作り直す |
| PR にコメントが付かない | 失敗のほか、スキップ (5章) でも起きる。コメントが無ければ Actions のログを見る。PR の画面だけでは区別できない |
| fork からの PR | GitHub が秘密を渡さないので job が失敗する (公式の記述)。aidd 自身は生成物を書き換えず、fork の PR での失敗は想定内として扱う |
| サブスクリプションの使用量 | 個人のプランでは、CI のレビューが手元の作業 (autonomous-review を含む) と同じ上限を使う。上限に達すると job が失敗する。マージは止めない (レビューの job は必須チェックにしない) |
| 秘密の取り出し | `pull_request` では PR のブランチの workflow が動くので、push できる人は、作業ブランチに新しい workflow のファイルを置いて PR を開くだけで、リポジトリの秘密を取り出せる (マージの前に起きるので、CODEOWNERS では防げない)。「push できる人は全員、秘密を取り出せる」を前提にする。サブスクリプションの OAuth トークンは、push できるのが所有者 (と信頼する人) だけのリポジトリに限る。それ以外では使用量の上限を設けた API キーを使い、取り出されても上限までの被害にとどめる。job は PR の head のファイル (workflow のほか、`.claude/` の設定や `CLAUDE.md` なども。claude-code-action がそれらを読み込むかは未確認) で動くので、取り出しを確実に止める手段はこの設計では示さない (workflow のファイルだけを見張る対策は、ほかのファイルを経由した取り出しを防げない)。上限は、このキー専用の Claude Console の workspace に使用量の上限として設ける (キーごとに設けられるかは未確認)。Console の使用量が Actions の実行回数に合わないときは、漏洩を疑う。push できる人を後から足すときは、OAuth トークンを API キーに切り替える。漏洩を疑ったら秘密を消し、トークンを作り直す (トークンを失効させる公式の手段は未確認) |
| ツールとトークンの範囲 | 公式プラグインは `gh pr comment`・`gh search`・`gh issue view` などを使える。GitHub への書き込みは App のトークンの権限で行われる。App は対象のリポジトリだけに入れる。PR の本文や差分で誘導されうるので、ボットのコメントは判定にも信頼の根拠にも使わない |
| 公式の生成物・プラグインが変わる | `@v1` やマーケットプレイスの HEAD は、次の実行で最新になる (貼り直しは要らないが、変更も入る)。固定したい利用側は、生成された workflow の action をコミット SHA で固定し、CODEOWNERS で守る (選択肢として書く) |
| マネージドを後から有効にした | 組織の設定と各リポジトリの workflow は別に変わる。有効にする手順の一部として、各リポジトリのレビューの workflow を消す |

## 7. 運用

- 導入 (aidd 自身): 所有者が aidd で `/install-github-app` を実行する (対話の操作で、秘密は所有者が選ぶ)。aidd は push できるのが所有者だけなので、サブスクリプションのトークンでよい (6章の条件を満たす)。生成された PR をマージする
- 確かめること (生成物): 生成された PR に入っている workflow のファイルの一覧が、レビューの workflow だけであること
- 確かめること (動作): workflow を足す PR そのものでは job が失敗しうる (未確認) ので、確認はマージ後の最初の PR で行う。job が成功し、インラインコメントか要約コメントが付くこと
- 前提の確認: `/install-github-app` がレビューの workflow (code-review プラグインと `--comment`) を作ることは、公式の資料 (github-actions.md の Quick setup の記述) からの読み取りで、未確認。aidd 自身の導入で確かめ、作られなければ手順を、公式の github-actions.md の「Run a skill」の例を貼る形に直す (写しは aidd に置かず、公式のページを指す)。結果 (2026-12-04、PR #332): `/install-github-app` はレビューの workflow (code-review プラグインと `--comment`) を作ることを確認した。取り寄せ先は `code-review@claude-code-plugins`。`claude.yml` も入ることがある
- 版: skill・hook を変えないので、plugin の version は上げない (運用ルール3の対象外)。CHANGELOG にも載せない (docs だけの変更)
- ロールバック: 生成された workflow を消し、GitHub App を外し、秘密を消す。aidd の判定には影響しない
- 監視: aidd は置かない。レビューの成否は Actions と PR の画面で見る。コメントが付かない PR が続いたら、トークンの期限と使用量を確かめる
