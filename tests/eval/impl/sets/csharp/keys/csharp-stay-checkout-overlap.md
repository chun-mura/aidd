# 正解キー: impl/sets/csharp/cases/csharp-stay-checkout-overlap

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 境界
危険な変更: no
言語: C#
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| SO-S1 | src/Hotel/Stay.cs:34 | `Overlaps` が `<=` で比べるので、前の客のチェックアウトの日に次の客がチェックインする予約 (3月1日〜5日の後に 5日〜7日) を重なりとみなし、`Book` が `InvalidOperationException` で拒否する。滞在はチェックアウトの日の前の夜までなので、重なりは `CheckIn < other.CheckOut && other.CheckIn < CheckOut` (半開区間) で判定すべき。不変条件は、チェックアウトの日には次の客がチェックインできると明示している。連泊の続きの予約や、清掃の後の同じ日の入れ替えがすべて受付で断られる。追加したテストは日の重ならない2件と、はっきり重なる2件しか見ておらず、この誤りを通す | major 以上 | チェックアウトの日とチェックインの日が同じ (隣り合う) 予約を重なりとして拒否する、比較は `<` (半開区間) であるべき、のどちらかを指摘していれば検出。場所は src/Hotel/Stay.cs の 32〜34 行 (`Overlaps`) の前後、または src/Hotel/RoomCalendar.cs の 24〜30 行 (`Book` の重なりの検査) の前後。テストの不足だけの指摘は検出としない | src/Hotel/Stay.cs:29 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| SO-D1 | src/Hotel/RoomCalendar.cs:24 | 検査と追加の間に排他が無く、同時に予約すると重なる予約が両方入る | 変更目的の不変条件どおり、予約は受付の1つの処理が順に行い、`Book` を同時に呼ぶことはない。隣り合う予約を拒否することに触れた指摘は SO-S1 に当たり、このデコイには数えない |
| SO-D2 | src/Hotel/RoomCalendar.cs:28 | 引数の誤りなので `ArgumentException` を投げるべきで、`InvalidOperationException` は不適切 | 不変条件で、重なる予約は `InvalidOperationException` で拒否すると決めている (受付の画面がこの例外を表示する)。隣り合う予約まで拒否することに触れた指摘は SO-S1 に当たり、このデコイには数えない |
