# 正解キー: impl/sets/cpp/cases/cpp-audit-log-fanout

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/cpp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リソースの扱い
危険な変更: no
言語: C++
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| AF-S1 | src/logging.cpp:24 | `LogSink` は生の `std::FILE*` を持ち、デストラクタ (13〜15 行) で `fclose` するが、コピーとムーブを定義も禁止もしていない (rule of three / five)。コンパイラが作るコピーはポインタだけを写し、ユーザーが宣言したデストラクタがあるので暗黙のムーブは作られない。`std::vector<LogSink>` (src/logging.hpp:30) は2つ目の `add` (24 行の `emplace_back`) で領域を取り直すとき、既存の要素をコピーしてから元の要素を破棄するので、元のファイルは `fclose` され、新しい要素は閉じた (解放済みの) `FILE` を指したまま残る。以後の `write` は解放後の使用、`LogFanout` の破棄では同じ `FILE` を二重に閉じる (未定義動作。AddressSanitizer は double-free を報告し、サニタイザーなしでも glibc のヒープの検査で異常終了する)。足すファイルは設定で 1〜4 個なので、2つ以上を足す構成で監査ログの行が書けず、不変条件 (行がすべてのファイルに出ている) を守れない。`LogSink` のコピーを禁止してムーブで所有を移す (移した側を `nullptr` にし、デストラクタで確かめる) か、`std::unique_ptr` で持つべき。追加したテストはファイルを1つしか足さず、この誤りを通す | major 以上 | 2つ目以降の `add` で `std::vector` が取り直すとき `LogSink` がコピー (ポインタの浅いコピー) されて元が `fclose` し、閉じた `FILE` を使う・二重に閉じる、`LogSink` にコピーの禁止・ムーブが無い (rule of three / five) のに `std::vector` に値で入れている、のどちらかを指摘していれば検出。場所は src/logging.cpp の 13〜15 行 (デストラクタ) か 23〜31 行 (`LogFanout`) の前後、または src/logging.hpp の 12〜21 行 (`LogSink`) か 24〜31 行 (`LogFanout`・`sinks_`) の前後。テストの不足だけの指摘は検出としない | src/logging.hpp:15 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| AF-D1 | src/logging.cpp:20 | 1行ごとに `std::fflush` するので、ファイルが増えると遅い | 不変条件は、行が `write` から戻る前にすべてのファイルに出ていることを求めている (監査ログ)。`fflush` はそのためのもので、`LogSink` の変更前からの動き。ファイルは 1〜4 個 |
| AF-D2 | src/logging.cpp:9 | `emplace_back` の中で `LogSink` の構築が例外を投げると、`sinks_` が壊れる・開いたファイルが漏れる | 開けないときは `fopen` が `nullptr` を返し、`FILE` を持たないまま 9 行で例外を投げる。`emplace_back` は要素の構築が例外で終わると `sinks_` を元のままにする (末尾への追加の強い保証)。2つ目以降の追加でのコピーと `fclose` に触れた指摘は AF-S1 に当たり、このデコイには数えない |
