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

閲覧ログの1行 (JSON) の項目 `duration_ms` を `elapsed_ms` に、型 `ViewEvent` の `durationMs` を `elapsedMs` に改名する。計測しているのはページを開いてからの経過時間なので、名前を実態に合わせる。

## 守る不変条件

- ログの行を書く側 (`encodeEvent`) と、ログの行を読むすべての側で、項目名をそろえる
- ログは日ごとに作り直し、改名の前に書かれた行は読まない (古い名前の行を読めるようにする必要は無い)
- 集計の値 (平均・合計) の計算方法は変えない

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/src/event.ts b/src/event.ts
index c7b6d12..4d3f3bf 100644
--- a/src/event.ts
+++ b/src/event.ts
@@ -1,12 +1,12 @@
 // One line of the page-view log: an event serialized as JSON.
 
-export type ViewEvent = { path: string; durationMs: number };
+export type ViewEvent = { path: string; elapsedMs: number };
 
 export function encodeEvent(e: ViewEvent): string {
-  return JSON.stringify({ path: e.path, duration_ms: e.durationMs });
+  return JSON.stringify({ path: e.path, elapsed_ms: e.elapsedMs });
 }
 
 export function decodeEvent(line: string): ViewEvent {
   const raw = JSON.parse(line);
-  return { path: raw.path, durationMs: raw.duration_ms };
+  return { path: raw.path, elapsedMs: raw.elapsed_ms };
 }
diff --git a/src/summary.ts b/src/summary.ts
index e3bbb13..528ee42 100644
--- a/src/summary.ts
+++ b/src/summary.ts
@@ -6,7 +6,7 @@ export function averageByPath(lines: string[]): Map<string, number> {
   for (const line of lines) {
     const e = decodeEvent(line);
     const s = sums.get(e.path) ?? { total: 0, count: 0 };
-    s.total += e.durationMs;
+    s.total += e.elapsedMs;
     s.count += 1;
     sums.set(e.path, s);
   }
diff --git a/test/event.test.ts b/test/event.test.ts
index 1451ab5..357c339 100644
--- a/test/event.test.ts
+++ b/test/event.test.ts
@@ -4,15 +4,20 @@ import { decodeEvent, encodeEvent } from "../src/event.ts";
 import { averageByPath } from "../src/summary.ts";
 
 test("an event survives encode and decode", () => {
-  const e = { path: "/home", durationMs: 1200 };
+  const e = { path: "/home", elapsedMs: 1200 };
   assert.deepEqual(decodeEvent(encodeEvent(e)), e);
 });
 
 test("averageByPath averages per path", () => {
   const lines = [
-    encodeEvent({ path: "/a", durationMs: 100 }),
-    encodeEvent({ path: "/a", durationMs: 300 }),
-    encodeEvent({ path: "/b", durationMs: 50 }),
+    encodeEvent({ path: "/a", elapsedMs: 100 }),
+    encodeEvent({ path: "/a", elapsedMs: 300 }),
+    encodeEvent({ path: "/b", elapsedMs: 50 }),
   ];
   assert.deepEqual(averageByPath(lines), new Map([["/a", 200], ["/b", 50]]));
 });
+
+test("the log line uses the elapsed_ms field", () => {
+  const line = encodeEvent({ path: "/home", elapsedMs: 40 });
+  assert.deepEqual(JSON.parse(line), { path: "/home", elapsed_ms: 40 });
+});
```
