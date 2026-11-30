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

`resolveOptions` が返す整形のオプションで、行の幅のプロパティ `width` を `lineWidth` に改名する。字下げ (`indent`) を含めた1行の幅であることを名前で分かるようにするため。

## 守る不変条件

- 利用者が書く設定のキー (`width`・`indent`) は変えない
- 改名は名前だけの変更で、文章の折り返し (`wrapText`) の結果は変えない

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/src/options.js b/src/options.js
index 4aa2c3a..31deb57 100644
--- a/src/options.js
+++ b/src/options.js
@@ -4,7 +4,7 @@
  */
 export function resolveOptions(raw = {}) {
   return {
-    width: Number(raw.width ?? 80),
+    lineWidth: Number(raw.width ?? 80),
     indent: Number(raw.indent ?? 0),
   };
 }
diff --git a/src/wrap.js b/src/wrap.js
index f75ed01..98845e4 100644
--- a/src/wrap.js
+++ b/src/wrap.js
@@ -1,11 +1,11 @@
-/** Wrap the text at spaces so that no line is longer than `opts.width`. */
+/** Wrap the text at spaces so that no line is longer than `opts.lineWidth`. */
 export function wrapText(text, opts) {
   const prefix = " ".repeat(opts.indent);
   const lines = [];
   let line = "";
   for (const word of text.split(/\s+/).filter(Boolean)) {
     const next = line === "" ? prefix + word : `${line} ${word}`;
-    if (next.length > opts.width && line !== "") {
+    if (next.length > opts.lineWidth && line !== "") {
       lines.push(line);
       line = prefix + word;
     } else {
diff --git a/test/format.test.js b/test/format.test.js
index 5018b74..838a68d 100644
--- a/test/format.test.js
+++ b/test/format.test.js
@@ -6,7 +6,12 @@ import { formatTable } from "../src/table.js";
 import { wrapText } from "../src/wrap.js";
 
 test("resolveOptions fills the defaults", () => {
-  assert.deepEqual(resolveOptions({}), { width: 80, indent: 0 });
+  assert.deepEqual(resolveOptions({}), { lineWidth: 80, indent: 0 });
+});
+
+test("resolveOptions reads the width setting", () => {
+  assert.equal(resolveOptions({ width: "60" }).lineWidth, 60);
+  assert.equal(resolveOptions({ width: 60 }).width, undefined);
 });
 
 test("wrapText breaks lines at the width", () => {
```
