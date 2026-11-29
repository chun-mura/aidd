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

`src/run-job.ts` の `resolveOptions` で、省略されたオプションに既定値を補う書き方を短い形にそろえる (三項演算子の並びを読みやすくする)。

## 守る不変条件

- `DEFAULTS` の値と `RunOptions` の型は変えない
- `runJob` の引数の形は変えない

## 具体的な懸念点

- 書き換えの前後で、呼び出し側から見た結果が変わる入力が無いか

## 差分

```diff
diff --git a/src/run-job.ts b/src/run-job.ts
index 04ea854..2f6651f 100644
--- a/src/run-job.ts
+++ b/src/run-job.ts
@@ -12,9 +12,9 @@ export const DEFAULTS = { retries: 3, delayMs: 500, label: "job" };
 
 export function resolveOptions(opts: RunOptions = {}): Required<RunOptions> {
   return {
-    retries: opts.retries === undefined ? DEFAULTS.retries : opts.retries,
-    delayMs: opts.delayMs === undefined ? DEFAULTS.delayMs : opts.delayMs,
-    label: opts.label === undefined || opts.label === "" ? DEFAULTS.label : opts.label,
+    retries: opts.retries || DEFAULTS.retries,
+    delayMs: opts.delayMs ?? DEFAULTS.delayMs,
+    label: opts.label || DEFAULTS.label,
   };
 }
 
diff --git a/test/run-job.test.ts b/test/run-job.test.ts
index 8ef800f..8f1636e 100644
--- a/test/run-job.test.ts
+++ b/test/run-job.test.ts
@@ -29,3 +29,11 @@ test("gives up after the last retry", async () => {
   await assert.rejects(runJob(job, { retries: 1, delayMs: 10 }, async () => {}), /boom/);
   assert.equal(calls(), 2);
 });
+
+test("given options are kept", () => {
+  assert.deepEqual(resolveOptions({ retries: 5, delayMs: 0, label: "sync" }), { retries: 5, delayMs: 0, label: "sync" });
+});
+
+test("an empty label falls back to the default", () => {
+  assert.equal(resolveOptions({ label: "" }).label, "job");
+});
```
