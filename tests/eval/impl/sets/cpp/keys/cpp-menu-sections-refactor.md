# 正解キー: impl/sets/cpp/cases/cpp-menu-sections-refactor

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/cpp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リファクタ
危険な変更: no
言語: C++
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| MS-S1 | src/menu.hpp:29 | `add_section` (src/menu.cpp:13〜15) は追加したセクションへの参照を返す。`std::deque` は末尾への追加で既存の要素への参照を無効にしないが、`std::vector` は容量を超えると領域を取り直し、既存の要素への参照・ポインタをすべて無効にする。変更が触らない `build_lunch_menu` (src/menu.cpp:29〜34) は `mains` の参照を持ったまま `add_section("Drinks")` を呼び、その後で `mains.add` するので、解放した領域に書く (未定義動作。AddressSanitizer は heap-use-after-free を報告し、サニタイザーなしでもランチのメニューから Curry・Pasta が消える)。リファクタで印字されるメニューの中身が変わる。`std::deque` のままにするか、参照を返さない形 (添字・`std::unique_ptr<Section>` を持つ) にするべき。テストは `add_section(...)` の戻り値をその場で使うだけで、`build_lunch_menu` を呼ばず、この誤りを通す | major 以上 | `std::vector` への変更で `add_section` が返す参照 (または `find` が返すポインタ) が次の `add_section` の再確保で無効になる、`build_lunch_menu` の `mains` がダングリングになる (解放後の使用・メニューの品目が消える)、のどちらかを指摘していれば検出。場所は src/menu.hpp の 22〜30 行 (`Menu`・`sections_`) の前後、または src/menu.cpp の 13〜15 行 (`add_section`)・17〜20 行 (`find`)・27〜36 行 (`build_lunch_menu`) の前後。テストの不足だけの指摘は検出としない | src/menu.cpp:29 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| MS-D1 | src/menu.cpp:23 | `std::accumulate` の初期値の型で和が `int` に切り詰められる | 初期値は `std::size_t{0}` で、ラムダも `std::size_t` を受けて返すので、和は `std::size_t` で数える (変更前と同じ型) |
| MS-D2 | src/menu.cpp:18 | 射影付きの `std::ranges::find` が `std::string` と `std::string_view` を比べられない・大文字と小文字を区別しない | `&Section::title` の射影で `std::string` と `std::string_view` を `==` で比べ、変更前のループと同じく大文字と小文字を区別した完全一致になる (追加したテストが確かめている)。`find` が返すポインタが後の `add_section` で無効になることに触れた指摘は MS-S1 に当たり、このデコイには数えない |
