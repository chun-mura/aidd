# 正解キー: impl/sets/csharp/cases/csharp-overdue-lazy-query

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リファクタ
危険な変更: no
言語: C#
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| OL-S1 | src/Billing/Ledger.cs:24 | `Overdue` が、写した一覧ではなく内部の `List<Invoice>` に対する遅延評価の `Where` を返すようになった。差分に無い `Reminders.SendAll` はこの列挙の途中で `MarkReminded` を呼び、`_invoices[index] = ...` で一覧の要素を置き換えるので、次の `MoveNext` で `InvalidOperationException` (Collection was modified) になる。督促の日次の処理は、期日を過ぎた請求書が1件でもあると最初の1通を送った後に例外で止まり、2件目以降には毎回届かない。変更前は `List` に写して返していたので、列挙の途中の書き換えは影響しなかった。`ToList()` で写して返すべき。追加したテストは `Overdue` を列挙し終えてから `MarkReminded` を呼んでおり、この挙動の変化を通す | major 以上 | `Overdue` が遅延評価 (内部の一覧の生きたビュー) を返す、`SendAll` の列挙中の `MarkReminded` で「コレクションが変更された」例外になる、`ToList()` などで写すべき、のどれかを指摘していれば検出。場所は src/Billing/Ledger.cs の 22〜24 行 (`Overdue`) か 34 行 (`MarkReminded` の置き換え) の前後、または src/Billing/Reminders.cs の 26〜29 行 (`SendAll` のループ) の前後。テストの不足だけの指摘は検出としない | src/Billing/Reminders.cs:29 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| OL-D1 | src/Billing/Ledger.cs:17 | `FirstOrDefault` が見つからないときに既定値を返し、例外にならなくなる | `Invoice` は参照型のレコードなので見つからなければ `null` で、`?? throw` が変更前と同じ `KeyNotFoundException` を投げる (テストが無い番号を確かめている) |
| OL-D2 | src/Billing/Ledger.cs:20 | `Sum` は空の一覧で例外になる・桁あふれの扱いが変わる | `Enumerable.Sum` は空なら `0` を返す (追加したテストが空の台帳を確かめている)。`decimal` の加算は変更前の `+=` と同じく、桁あふれで `OverflowException` になる |
