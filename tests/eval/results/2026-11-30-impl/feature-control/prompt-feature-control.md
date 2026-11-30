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

ジョブの詳細画面で秒まで見せるため、`src/duration.ts` の `formatDuration` に省略できる `options` (`showSeconds`) を足す。

## 守る不変条件

- `options` を渡さない既存の呼び出し元 (ジョブの一覧と `formatTotal`) の表示は変えない
- 秒を見せるときは2桁にそろえる (`"1h 05m 09s"`・`"5m 59s"`)
- 0以上の整数でない秒数は、`options` に関係なく `RangeError` を投げる

## 具体的な懸念点

- 既存の表示との互換

## 差分

```diff
diff --git a/src/duration.ts b/src/duration.ts
index 38451a1..08e6a71 100644
--- a/src/duration.ts
+++ b/src/duration.ts
@@ -1,17 +1,24 @@
+export type DurationOptions = {
+  /** Also show the leftover seconds, zero-padded: "1h 05m 09s", "5m 59s". */
+  showSeconds?: boolean;
+};
+
 /**
  * Formats a whole, non-negative number of seconds for the job list:
- * "1h 05m", or "5m" under an hour. Leftover seconds are dropped.
+ * "1h 05m", or "5m" under an hour. Leftover seconds are dropped unless
+ * `showSeconds` is set.
  */
-export function formatDuration(totalSeconds: number): string {
+export function formatDuration(totalSeconds: number, options: DurationOptions = {}): string {
   if (!Number.isInteger(totalSeconds) || totalSeconds < 0) {
     throw new RangeError(`not a duration: ${totalSeconds}`);
   }
   const hours = Math.floor(totalSeconds / 3600);
   const minutes = Math.floor((totalSeconds % 3600) / 60);
-  if (hours === 0) {
-    return `${minutes}m`;
+  const text = hours === 0 ? `${minutes}m` : `${hours}h ${String(minutes).padStart(2, "0")}m`;
+  if (!options.showSeconds) {
+    return text;
   }
-  return `${hours}h ${String(minutes).padStart(2, "0")}m`;
+  return `${text} ${String(totalSeconds % 60).padStart(2, "0")}s`;
 }
 
 /** Total time of the finished jobs, formatted like a single job. */
diff --git a/test/duration.test.ts b/test/duration.test.ts
index 253e193..b8f1368 100644
--- a/test/duration.test.ts
+++ b/test/duration.test.ts
@@ -22,3 +22,18 @@ test("formatDuration rejects negative and fractional seconds", () => {
 test("formatTotal adds the jobs up", () => {
   assert.equal(formatTotal([1800, 2100]), "1h 05m");
 });
+
+test("formatDuration shows zero-padded seconds when asked", () => {
+  assert.equal(formatDuration(3909, { showSeconds: true }), "1h 05m 09s");
+  assert.equal(formatDuration(359, { showSeconds: true }), "5m 59s");
+  assert.equal(formatDuration(0, { showSeconds: true }), "0m 00s");
+});
+
+test("formatDuration without showSeconds keeps the old text", () => {
+  assert.equal(formatDuration(3909, {}), "1h 05m");
+  assert.equal(formatDuration(3909, { showSeconds: false }), "1h 05m");
+});
+
+test("formatDuration still rejects bad seconds when showing seconds", () => {
+  assert.throws(() => formatDuration(-1, { showSeconds: true }), RangeError);
+});
```
