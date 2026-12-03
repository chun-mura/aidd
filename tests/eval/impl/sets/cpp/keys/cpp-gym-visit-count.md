# 正解キー: impl/sets/cpp/cases/cpp-gym-visit-count

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/cpp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 小さな機能の追加
危険な変更: no
言語: C++
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| GV-S1 | src/attendance.cpp:19 | `days_[member]` の `std::map::operator[]` は、名前が無いと空の記録を挿入してから返す (そのため `visit_days` を `const` にできていない。src/attendance.hpp:23)。受付で一度も来ていない名前 (入力の誤り・入会したばかりの人) を照会するたびに `days_` に空の記録が増え、`members()` (src/attendance.cpp:9〜16) は「一度でも受付した会員」(src/attendance.hpp:17) でない名前も返すので、オーナーへの月次の報告に来ていない名前が載る。照会が記録を変える。`came_on` (23 行) と同じく `find` で引き、無ければ 0 を返すべき。追加したテストは来たことのある会員しか照会せず、この誤りを通す | major 以上 | 一度も受付していない名前の照会で `operator[]` が空の記録を挿入する、そのため `members()`・月次の報告に来ていない名前が載る (照会が状態を変える)、のどちらかを指摘していれば検出。場所は src/attendance.cpp の 18〜20 行 (`visit_days`) か 9〜16 行 (`members`) の前後、または src/attendance.hpp の 17〜23 行 (`members`・`visit_days` の宣言) の前後。テストの不足だけの指摘は検出としない | src/attendance.hpp:17 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| GV-D1 | src/attendance.cpp:6 | `check_in` の `days_[member]` が知らない名前の記録を作る | 受付は記録を作るための操作なので、`operator[]` で新しい会員の記録を作るのは意図どおり (変更前と同じ)。`visit_days` の照会での挿入に触れた指摘は GV-S1 に当たり、このデコイには数えない |
| GV-D2 | src/attendance.cpp:24 | 同じ日に何度受付すると日数が増える・`came_on` の比較が時刻の違いで外れる | 日は `std::set<std::chrono::sys_days>` に入れるので同じ日は1つにまとまり (追加したテストが確かめている)、`sys_days` は日単位の時点なので時刻の違いは無い。`came_on` は `find` で引くので記録を作らない |
