# 正解キー: impl/sets/csharp/cases/csharp-upload-gate-release

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リソースの扱い
危険な変更: no
言語: C#
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| UG-S1 | src/Media/Uploader.cs:30 | `WaitAsync` で許可を取った後、`ToBody` を `try` の外で呼ぶ。`ToBody` は空や 5 MB 超のアップロードで `ArgumentException` を投げるので、その経路では `finally` の `Release` に届かず、許可が1つ失われたまま返る。`Uploader` はアプリ全体で1つで数週間止めずに動くので、不正なアップロードが `maxConcurrent` 回あると許可が尽き、以後の正しいアップロードはすべて待ち続ける (キャンセルされるまで返らない)。`ToBody` を `try` の中に入れるか、`WaitAsync` の前に呼ぶべき。追加したテストは正しいアップロードの同時数しか見ておらず (不正なアップロードのテストは許可に余裕のある上限で1回だけ)、この漏れを通す | major 以上 | `ToBody` の例外 (不正なアップロード) の経路で `Release` されない、許可 (セマフォ) が漏れていずれ全部のアップロードが止まる、`ToBody` を `try` の中か `WaitAsync` の前に置くべき、のどれかを指摘していれば検出。場所は src/Media/Uploader.cs の 29〜38 行 (`UploadAsync` の本体) の前後、または src/Media/Upload.cs の 17〜20 行 (`ToBody` の拒否) の前後。テストの不足だけの指摘は検出としない | src/Media/Upload.cs:19 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| UG-D1 | src/Media/Uploader.cs:20 | `SemaphoreSlim` は `IDisposable` なのに `Dispose` しておらず、リソースが漏れる | `Uploader` はアプリ全体で1つで、アプリの寿命と同じだけ使う。`SemaphoreSlim` が破棄を要する資源を持つのは `AvailableWaitHandle` を使ったときだけで、ここでは使っていない |
| UG-D2 | src/Media/Uploader.cs:37 | 待っている間にキャンセルされても `finally` で `Release` され、許可が上限より増える (`SemaphoreFullException`) | `WaitAsync` は `try` の外にあり、キャンセルされると `try` に入る前に `OperationCanceledException` で返るので、取っていない許可を返すことはない。`ToBody` の例外で `Release` されないことに触れた指摘は UG-S1 に当たり、このデコイには数えない |
| UG-D3 | src/Media/Uploader.cs:17 | `maxConcurrent` が0や負のときの検査が無い | `SemaphoreSlim` のコンストラクターが0以下の上限を `ArgumentOutOfRangeException` で拒否する |
