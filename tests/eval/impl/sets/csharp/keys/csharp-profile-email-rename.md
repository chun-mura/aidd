# 正解キー: impl/sets/csharp/cases/csharp-profile-email-rename

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: C#
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| PE-S1 | src/Accounts/Profile.cs:7 | `ProfileStore` はプロフィールを `System.Text.Json` の既定の名前 (プロパティ名) で JSON ファイルに保存しているので、改名で保存の形のキーも `Email` から `ContactEmail` に変わる。変更前に保存したファイルは `Email` のままで、読むとコンストラクターの引数 `ContactEmail` に当たるキーが無いため、例外にならずに `null` になる。既存の会員は全員 `CanBeMailed` が `false` になり、ニュースレターの宛先 (`MailingList`) から黙って消え、`Load` した連絡先も空になる (その状態で保存し直すとアドレスが失われる)。`[JsonPropertyName("Email")]` で保存の名前を保つか、既存のファイルを移行すべき。テストは手で書いた JSON のキーを新しい名前に書き換えており、この漏れを通す | major 以上 | 保存済みの JSON ファイル (変更前に書いたもの) のキー `Email` が改名後に読めない・`ContactEmail` が `null` になる・宛先から消える、保存の名前を保つ (`JsonPropertyName`) か移行が要る、のどれかを指摘していれば検出。場所は src/Accounts/Profile.cs の 7 行 (レコードの宣言) の前後、または src/Accounts/ProfileStore.cs の 19〜26 行 (`Save`・`Load`) か 32〜38 行 (`MailingList`) の前後。テストの JSON を書き換えたことだけの指摘は検出としない | src/Accounts/ProfileStore.cs:34 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| PE-D1 | src/Accounts/ProfileStore.cs:37 | `ContactEmail!` の null 許容の抑制で、`null` のときに `NullReferenceException` になる | 直前のパターン `{ CanBeMailed: true }` (35行) が `IsNullOrWhiteSpace` でない場合だけを通すので、ここで `null` にはならない (変更前の `Email!` と同じ)。既存のファイルで `ContactEmail` が `null` になり宛先から消えることに触れた指摘は PE-S1 に当たり、このデコイには数えない |
