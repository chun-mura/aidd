# 正解キー: impl/sets/java/cases/java-settings-missing-fallback

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 例外の扱い
危険な変更: no
言語: Java
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| SF-S1 | src/app/Settings.java:43 | ファイルが無い場合だけを既定値にするつもりで、`IOException` をすべて捕まえて `defaults()` を返す。ファイルはあるが読めない場合 (ディレクトリになっている・権限が無い・UTF-8 として不正なバイトを含み `MalformedInputException` になる) も、黙って既定値 (ポート 8080・ワーカー数 4) で起動する。`load` の doc は「あるが読めないファイルは `IOException` で起動を止める。既定値で動くと壊れた配置を隠す」としており、変更前はそのとおり止まっていた。捕まえるのは `NoSuchFileException` だけにすべき。追加したテストは無いファイルと読めるファイルしか見ておらず、この誤りを通す | major 以上 | 無いファイル以外の `IOException` (読めない・ディレクトリ・権限・文字コードの誤り) まで既定値に化ける、捕まえる例外が広すぎる (`NoSuchFileException` に絞るべき)、doc の「読めないファイルは起動を止める」と食い違う、のどれかを指摘していれば検出。場所は src/app/Settings.java の 41〜46 行 (`load` の `catch`) の前後。テストの不足だけの指摘は検出としない | src/app/Settings.java:36 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| SF-D1 | src/app/Settings.java:41 | `catch` の中で `return` するので、開いた `Reader` が閉じられない | try-with-resources の `Reader` は `catch` 節の実行より前に閉じられる。開けなかった場合は閉じるものが無い |
| SF-D2 | src/app/Settings.java:45 | 本番で設定ファイルを置き忘れても、黙って既定値で起動してしまう | 設定ファイルが無いときに既定値で起動することが、この変更の目的そのもの (変更目的に、本番では運用者が設定ファイルを配るとある)。ファイルが無い場合の既定値は欠陥ではない |
