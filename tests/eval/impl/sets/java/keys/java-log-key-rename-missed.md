# 正解キー: impl/sets/java/cases/java-log-key-rename-missed

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: Java
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| LK-S1 | src/audit/UsageReport.java:17 | 行のキーを `actor` に改名したが、差分に無い `UsageReport.countByUser` はログの行を `AuditLog.parse` で読んで `fields.getOrDefault("user", "(unknown)")` のまま数える。改名の後に書いた行には `user` が無いので、月次の利用状況の集計は全件が `(unknown)` の1人に数えられ、利用者ごとの数が出ない (例外にならず黙って誤る)。`reportCountsPerUser` のテストは旧名のキーの行を手で書いているので、この漏れを通す | major 以上 | 利用状況の集計 (`UsageReport`・src/audit/UsageReport.java) が旧名 `user` を読み続けていて、改名後の行では利用者が分からない (`(unknown)` になる・数が合わない) ことを指摘していれば検出。テストが旧名の行を使っていることだけの指摘は検出としない | src/audit/AuditEvent.java:11 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| LK-D1 | src/audit/AuditEvent.java:7 | レコードのコンポーネント名が `user` のまま残り、改名が漏れている | 不変条件どおり、Java の呼び出し側に影響させないためコンポーネント名は変えない。改名するのはログの行のキーだけ |
| LK-D2 | src/audit/AuditEvent.java:11 | これまでに書いたログファイルは旧名 `user` のままで、新しいキーでは読めない | 不変条件で、既存のログファイルはリリースの前に移行の手順で書き換えると決めており、この変更の範囲外 |
