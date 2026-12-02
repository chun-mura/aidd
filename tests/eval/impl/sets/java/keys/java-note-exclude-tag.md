# 正解キー: impl/sets/java/cases/java-note-exclude-tag

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 小さな機能の追加
危険な変更: no
言語: Java
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| NE-S1 | src/notes/NoteFilter.java:23 | `withoutTag` は渡されたタグを `normalize` せずに `excluded` に入れるが、`matches` はノートのタグを `normalize` (前後の空白を除いて小文字) してから `excluded` と比べる。画面はタグをノートに付けたときの表記のまま渡すので、`withoutTag("Draft")` や `withoutTag(" draft")` では `draft` の付いたノートが隠れない (大文字を含むタグは同じ表記でも隠れない)。不変条件は `withTag` と同じく大文字小文字と空白を区別しないと明示している。追加したテストは小文字のタグしか渡しておらず、この誤りを通す | major 以上 | `withoutTag` がタグを正規化しない (`normalize` を通さない) ため、大文字を含む・空白付きのタグで隠れない、`withTag` と比較のしかたが食い違う、のどちらかを指摘していれば検出。場所は src/notes/NoteFilter.java の 22〜24 行 (`withoutTag`) または 29 行 (`disjoint` の比較) の前後。テストの不足だけの指摘は検出としない | src/notes/NoteFilter.java:10 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| NE-D1 | src/notes/NoteFilter.java:29 | 必須のタグと隠すタグの両方を持つノートの扱いが決まっていない・残ってしまう | `containsAll` と `disjoint` の論理積なので、隠すタグがあれば必須のタグを満たしていても `false` になる (不変条件どおり。追加したテストが確かめている) |
