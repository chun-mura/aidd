# 正解キー: impl/sets/csharp/cases/csharp-batch-cancel-swallowed

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 例外の扱い
危険な変更: no
言語: C#
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| BC-S1 | src/Shipping/BatchSender.cs:36 | 運送会社に拒否されたバッチだけを失敗にするつもりで、`catch (Exception)` ですべての例外を捕まえる。`OperationCanceledException` も捕まえるので、ホストの停止でトークンがキャンセルされても実行は止まらず、送っていた途中のバッチと、残りのバッチすべて (キャンセル済みのトークンで `SendAsync` がすぐ例外になる) を失敗として報告し、`SendAllAsync` は正常に返る。`SendAllAsync` の doc は「キャンセルは `OperationCanceledException` で実行を止め、ジョブが未送信のバッチを次の実行に回す」としており、変更前はそのとおり止まっていた。停止のたびに未送信のバッチが失敗として担当者の手作業に回り、ジョブは実行が終わったと扱う。捕まえるのは `HttpRequestException` に絞るか、キャンセルは捕まえずに投げ直すべき。追加したテストはキャンセルの無い経路しか見ておらず、この誤りを通す | major 以上 | キャンセル (`OperationCanceledException`・`TaskCanceledException`) まで捕まえて失敗に数える、キャンセルで実行が止まらない (doc と食い違う)、捕まえる例外が広すぎる (`HttpRequestException` に絞る・キャンセルを除くべき)、のどれかを指摘していれば検出。場所は src/Shipping/BatchSender.cs の 31〜39 行 (`try` と `catch`) の前後。テストの不足だけの指摘は検出としない | src/Shipping/BatchSender.cs:22 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| BC-D1 | src/Shipping/BatchSender.cs:33 | `await` に `ConfigureAwait(false)` が無く、同期コンテキストの上でデッドロックする | 呼ぶのは夜間のジョブのホストで、同期コンテキストを持たない。変更前も同じ `await` だった。待つ場所を変えた変更ではない |
