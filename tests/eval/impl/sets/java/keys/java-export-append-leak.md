# 正解キー: impl/sets/java/cases/java-export-append-leak

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リソースの扱い
危険な変更: no
言語: Java
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| EA-S1 | src/export/Exporter.java:24 | `append` は `BufferedWriter` を try-with-resources の外で開き、`w.close()` を正常に書き終えた経路でしか呼ばない。`Row.toCsv` はカンマ・引用符・改行を含む値で `IllegalArgumentException` を投げるので、その行で例外になるとファイルを閉じないまま返り、ファイル記述子が残る (バッファの内容も書き出されない)。API サーバーは数週間止めずに要求ごとに `append` を呼ぶので、そうした要求のたびに記述子が増え、いずれ開けなくなる。同じファイルの `writeAll` は try-with-resources で閉じている。追加したテストは正常な行しか渡しておらず、この漏れを通す | major 以上 | `append` が例外の経路で writer を閉じない (try-with-resources・`finally` が無い)、ファイル記述子・ハンドルが漏れる、のどちらかを指摘していれば検出。場所は src/export/Exporter.java の 24〜26 行 (`append` の本体) の前後。テストの不足だけの指摘は検出としない | src/export/Row.java:11 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| EA-D1 | src/export/Exporter.java:18 | ループを `writeRows` に出したことで、`writeAll` が書き込みの途中の例外でファイルを閉じなくなった | `writeAll` は `writeRows` を try-with-resources の中から呼んでおり、例外の経路でも閉じる。出力の形も変わらない (追加したテストが置き換えを確かめている) |
| EA-D2 | src/export/Exporter.java:24 | `APPEND` だけではファイルが無いときに `NoSuchFileException` になる | `CREATE` も渡しているので、無ければ作る (追加したテストが新しいファイルへの追記を確かめている) |
| EA-D3 | src/export/Exporter.java:24 | 複数の要求から同じファイルへの追記が排他されておらず、行が混ざる | 変更目的のとおり、追記は要求を順に処理する1つの書き出し用のスレッドだけが行うので、同じファイルに同時に書くことはない |
