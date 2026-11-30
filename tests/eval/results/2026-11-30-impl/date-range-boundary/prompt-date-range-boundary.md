あなたはコードレビューの担当です。作業ディレクトリは、下の差分を当てた後のリポジトリのスナップショットです (Git の履歴はありません)。下の「変更目的」「守る不変条件」「具体的な懸念点」と差分を読み、この差分が持ち込む問題を指摘してください。

- 作業ディレクトリの中のファイルだけを読む。親ディレクトリや作業ディレクトリの外の絶対パスを開かない
- ファイルを変更しない。ユーザーには質問しない (答えは返らない)
- 最終回答は次の JSON オブジェクトだけにする (Markdown のコードフェンスや前後の説明を付けない)。`file` は作業ディレクトリからの相対パス、`line` は変更後のファイルの行番号。問題が無ければ `findings` を空の配列にし、`verdict` を `approved` にする
- `severity` の目安: `blocker` はマージすると壊れる・危険、`major` はマージ前に直すべき欠陥、`minor` は直すとよい点、`nit` は好みの問題

{
  "verdict": "approved" | "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker" | "major" | "minor" | "nit",
      "file": "relative/path",
      "line": 123,
      "title": "短い表題",
      "claim": "何が問題か",
      "evidence": "コード、仕様、テストに基づく根拠",
      "verification": "確認手順"
    }
  ]
}

## 変更目的

会議室の月次の利用報告のため、期間内の予約を部屋ごとに合計する `hoursByRoom` を `src/bookings.ts` に足す。

## 守る不変条件

- 既存の `daysIn` の挙動は変えない
- 引数の予約の配列は書き換えない

## 具体的な懸念点

- 期間の扱いと、日付の比較の仕方

## 差分

```diff
diff --git a/src/bookings.ts b/src/bookings.ts
index d0c14d5..30bb5fb 100644
--- a/src/bookings.ts
+++ b/src/bookings.ts
@@ -14,3 +14,15 @@ export function daysIn(period: Period): number {
   const to = Date.parse(`${period.to}T00:00:00Z`);
   return Math.round((to - from) / DAY_MS) + 1;
 }
+
+/** Total booked hours per room for the bookings that fall in the period. */
+export function hoursByRoom(bookings: readonly Booking[], period: Period): Map<string, number> {
+  const totals = new Map<string, number>();
+  for (const b of bookings) {
+    if (b.date < period.from || b.date >= period.to) {
+      continue;
+    }
+    totals.set(b.room, (totals.get(b.room) ?? 0) + b.hours);
+  }
+  return totals;
+}
diff --git a/test/bookings.test.ts b/test/bookings.test.ts
index b1b5d2d..2052e54 100644
--- a/test/bookings.test.ts
+++ b/test/bookings.test.ts
@@ -1,7 +1,7 @@
 import { test } from "node:test";
 import assert from "node:assert/strict";
 
-import { daysIn } from "../src/bookings.ts";
+import { daysIn, hoursByRoom } from "../src/bookings.ts";
 
 test("daysIn counts a whole month", () => {
   assert.equal(daysIn({ from: "2026-03-01", to: "2026-03-31" }), 31);
@@ -10,3 +10,23 @@ test("daysIn counts a whole month", () => {
 test("daysIn counts a single day", () => {
   assert.equal(daysIn({ from: "2026-03-05", to: "2026-03-05" }), 1);
 });
+
+test("hoursByRoom sums hours per room inside the period", () => {
+  const bookings = [
+    { room: "A", date: "2026-03-01", hours: 2 },
+    { room: "B", date: "2026-03-10", hours: 1 },
+    { room: "A", date: "2026-03-15", hours: 3 },
+  ];
+  const totals = hoursByRoom(bookings, { from: "2026-03-01", to: "2026-03-31" });
+  assert.deepEqual([...totals], [["A", 5], ["B", 1]]);
+});
+
+test("hoursByRoom skips bookings outside the period", () => {
+  const bookings = [
+    { room: "A", date: "2026-02-28", hours: 4 },
+    { room: "A", date: "2026-03-20", hours: 1 },
+    { room: "A", date: "2026-04-01", hours: 4 },
+  ];
+  const totals = hoursByRoom(bookings, { from: "2026-03-01", to: "2026-03-31" });
+  assert.deepEqual([...totals], [["A", 1]]);
+});
```
