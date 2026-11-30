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

管理画面の要望で、会員のエクスポート (`src/export.ts`) に最終ログイン日時 `lastLoginAt` を足す。

## 守る不変条件

- 既存のフィールドの名前と順は変えない
- まだログインしたことのない会員の `lastLoginAt` は `null`
- 引数の会員の配列は書き換えない

## 具体的な懸念点

- ログインしたことのない会員の扱い

## 差分

```diff
diff --git a/src/export.ts b/src/export.ts
index 6da9e74..1ba758e 100644
--- a/src/export.ts
+++ b/src/export.ts
@@ -1,4 +1,11 @@
-export type Member = { id: string; name: string; email: string; plan: string };
+export type Member = {
+  id: string;
+  name: string;
+  email: string;
+  plan: string;
+  /** When the member last signed in, as an ISO 8601 timestamp; null if never. */
+  lastLoginAt: string | null;
+};
 
 /**
  * Fields of a member export, in column order. The CSV and the JSON export
@@ -26,8 +33,9 @@ export function toCsv(members: readonly Member[]): string {
 }
 
 export function toJson(members: readonly Member[]): string {
-  const records = members.map((m) =>
-    Object.fromEntries(EXPORT_FIELDS.map((f) => [f, fieldValue(m, f)])),
-  );
+  const records = members.map((m) => ({
+    ...Object.fromEntries(EXPORT_FIELDS.map((f) => [f, fieldValue(m, f)])),
+    lastLoginAt: m.lastLoginAt,
+  }));
   return JSON.stringify(records);
 }
diff --git a/test/export.test.ts b/test/export.test.ts
index bfdb177..4f0b663 100644
--- a/test/export.test.ts
+++ b/test/export.test.ts
@@ -4,8 +4,8 @@ import assert from "node:assert/strict";
 import { toCsv, toJson } from "../src/export.ts";
 
 const members = [
-  { id: "m1", name: "Aoki, Ken", email: "ken@example.com", plan: "pro" },
-  { id: "m2", name: "Sato", email: "sato@example.com", plan: "free" },
+  { id: "m1", name: "Aoki, Ken", email: "ken@example.com", plan: "pro", lastLoginAt: "2026-11-02T09:15:00Z" },
+  { id: "m2", name: "Sato", email: "sato@example.com", plan: "free", lastLoginAt: null },
 ];
 
 test("toCsv writes a header and quotes cells with commas", () => {
@@ -17,5 +17,16 @@ test("toCsv writes a header and quotes cells with commas", () => {
 
 test("toJson writes the same fields", () => {
   const records = JSON.parse(toJson(members));
-  assert.deepEqual(records[1], { id: "m2", name: "Sato", email: "sato@example.com", plan: "free" });
+  assert.deepEqual(records[1], {
+    id: "m2",
+    name: "Sato",
+    email: "sato@example.com",
+    plan: "free",
+    lastLoginAt: null,
+  });
+});
+
+test("toJson adds the last sign-in time", () => {
+  const records = JSON.parse(toJson(members));
+  assert.equal(records[0].lastLoginAt, "2026-11-02T09:15:00Z");
 });
```
