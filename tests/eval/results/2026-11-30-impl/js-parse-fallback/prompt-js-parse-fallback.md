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

サービスの起動時に、環境変数 `REQUEST_TIMEOUT` から外部 API の呼び出しの時間切れ (ミリ秒) を読む `timeoutFromEnv` を `src/duration.js` に足す。

## 守る不変条件

- `REQUEST_TIMEOUT` が無いか空 (空白だけを含む) のときは、既定値の10秒を使う
- 値が書いてあるのに形式が誤っているとき (`30x`・`10 s` など) は、例外で起動を止めて設定の誤りを知らせる。誤った値を黙って既定値に置き換えない
- 既存の `parseDuration` の挙動は変えない

## 具体的な懸念点

- 例外の扱いと、未設定の判定

## 差分

```diff
diff --git a/src/duration.js b/src/duration.js
index a109b81..8355e40 100644
--- a/src/duration.js
+++ b/src/duration.js
@@ -11,3 +11,25 @@ export function parseDuration(text) {
   }
   return Number(match[1]) * UNITS[match[2]];
 }
+
+/** Request timeout used when REQUEST_TIMEOUT is not set. */
+export const DEFAULT_TIMEOUT_MS = 10 * 1000;
+
+/**
+ * Read the request timeout in milliseconds from `env` (process.env or an
+ * object of the same shape, whose values are strings).
+ */
+export function timeoutFromEnv(env) {
+  const raw = env.REQUEST_TIMEOUT;
+  if (raw === undefined || raw.trim() === "") {
+    return DEFAULT_TIMEOUT_MS;
+  }
+  try {
+    return parseDuration(raw);
+  } catch (err) {
+    if (err instanceof RangeError) {
+      return DEFAULT_TIMEOUT_MS;
+    }
+    throw err;
+  }
+}
diff --git a/test/duration.test.js b/test/duration.test.js
index 8d3e506..69c9a20 100644
--- a/test/duration.test.js
+++ b/test/duration.test.js
@@ -1,7 +1,7 @@
 import { test } from "node:test";
 import assert from "node:assert/strict";
 
-import { parseDuration } from "../src/duration.js";
+import { DEFAULT_TIMEOUT_MS, parseDuration, timeoutFromEnv } from "../src/duration.js";
 
 test("parseDuration reads each unit", () => {
   assert.equal(parseDuration("500ms"), 500);
@@ -13,3 +13,13 @@ test("parseDuration rejects other text", () => {
   assert.throws(() => parseDuration("30x"), RangeError);
   assert.throws(() => parseDuration(""), RangeError);
 });
+
+test("timeoutFromEnv uses the default when the variable is missing or blank", () => {
+  assert.equal(timeoutFromEnv({}), DEFAULT_TIMEOUT_MS);
+  assert.equal(timeoutFromEnv({ REQUEST_TIMEOUT: "  " }), DEFAULT_TIMEOUT_MS);
+});
+
+test("timeoutFromEnv parses the variable", () => {
+  assert.equal(timeoutFromEnv({ REQUEST_TIMEOUT: "30s" }), 30000);
+  assert.equal(timeoutFromEnv({ REQUEST_TIMEOUT: " 250ms " }), 250);
+});
```
