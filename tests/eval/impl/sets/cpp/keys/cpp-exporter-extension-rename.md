# 正解キー: impl/sets/cpp/cases/cpp-exporter-extension-rename

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/cpp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: C++
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| ER-S1 | src/csv_exporter.hpp:24 | 変更が触らない `CsvExporter` は `virtual std::string file_extension() const` を `override` なしで上書きしている。基底の `file_extension` を `extension` に改名したので、`CsvExporter::file_extension` は何も上書きしない新しい仮想関数になり、エラーにも警告 (`-Wall -Wextra`) にもならない。`download_name` (src/exporter.hpp:25) は基底の既定の `extension()` (`".txt"`) を呼ぶので、CSV のダウンロードのファイル名が `sales.csv` から `sales.txt` に変わる (表計算のアプリで開かれなくなる)。改名は挙動を変えないはずだった。`CsvExporter` の関数も `extension` に改名して `override` を付けるべき。テストは `CsvExporter` の `render` と、テストの中の派生クラスの名前しか見ておらず、この漏れを通す | major 以上 | `CsvExporter` の `file_extension` が改名に追従していない・`override` が無いので上書きでなくなる、CSV のダウンロード名が `.txt` になる、のどちらかを指摘していれば検出。場所は src/csv_exporter.hpp の 8〜25 行 (`CsvExporter`) の前後、または src/exporter.hpp の 18〜26 行 (改名した `extension` の宣言と `download_name`) の前後。テストの不足だけの指摘は検出としない | src/csv_exporter.hpp:24 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| ER-D1 | src/exporter.hpp:14 | 基底のデストラクタが仮想でないので、基底のポインタで派生を破棄すると派生のデストラクタが呼ばれない | `virtual ~Exporter() = default;` で仮想になっている (変更前と同じ) |
| ER-D2 | src/csv_exporter.hpp:17 | セルの値の `,`・改行・`"` を引用符で囲まずに書くので、CSV が壊れる | `CsvExporter` のコメント (7 行) のとおり、セルはそのまま書く仕様で、この変更は書き出す中身を触らない (不変条件は中身を変えないことを求めている)。改名の漏れ・ファイル名の拡張子に触れた指摘は ER-S1 に当たり、このデコイには数えない |
