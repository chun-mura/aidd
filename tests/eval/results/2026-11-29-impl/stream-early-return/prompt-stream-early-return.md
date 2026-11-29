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

ログファイルのヘッダ (`MAGIC` の4バイトと、リトルエンディアンの uint32 のレコード数) からレコード数を読む `readRecordCount` を `src/logfile.ts` に足す。

## 守る不変条件

- 開いたファイルは、どの経路 (例外を含む) でも閉じてから返る。呼び出し側は1つのディレクトリにある多数のファイルを順に調べる
- ログファイルでないファイルと、8バイトに満たないファイルには、例外ではなく `null` を返す
- 既存の `readPrefix` と `isLogFile` の挙動は変えない

## 具体的な懸念点

- ヘッダの読み方と、ログファイルでないファイルの扱い

## 差分

```diff
diff --git a/src/logfile.ts b/src/logfile.ts
index 2272575..31c0c60 100644
--- a/src/logfile.ts
+++ b/src/logfile.ts
@@ -20,3 +20,18 @@ export async function isLogFile(path: string): Promise<boolean> {
   const prefix = await readPrefix(path, MAGIC.length);
   return prefix.toString("latin1") === MAGIC;
 }
+
+/**
+ * Return the record count from the 8-byte header (MAGIC, then a little-endian
+ * uint32), or null when the file is not a log file.
+ */
+export async function readRecordCount(path: string): Promise<number | null> {
+  const handle = await open(path, "r");
+  const header = Buffer.alloc(8);
+  const { bytesRead } = await handle.read(header, 0, header.length, 0);
+  if (bytesRead < header.length || header.toString("latin1", 0, 4) !== MAGIC) {
+    return null;
+  }
+  await handle.close();
+  return header.readUInt32LE(4);
+}
diff --git a/test/logfile.test.ts b/test/logfile.test.ts
index cc98495..79c736c 100644
--- a/test/logfile.test.ts
+++ b/test/logfile.test.ts
@@ -3,7 +3,7 @@ import assert from "node:assert/strict";
 import { mkdtemp, writeFile, rm } from "node:fs/promises";
 import { tmpdir } from "node:os";
 import { join } from "node:path";
-import { isLogFile, readPrefix } from "../src/logfile.ts";
+import { isLogFile, readPrefix, readRecordCount } from "../src/logfile.ts";
 
 async function withFile(body: Buffer, check: (path: string) => Promise<void>): Promise<void> {
   const dir = await mkdtemp(join(tmpdir(), "logfile-"));
@@ -26,3 +26,24 @@ test("isLogFile checks the magic", async () => {
   await withFile(Buffer.from("LOG1rest"), async (path) => assert.equal(await isLogFile(path), true));
   await withFile(Buffer.from("PNG!rest"), async (path) => assert.equal(await isLogFile(path), false));
 });
+
+function header(magic: string, count: number): Buffer {
+  const buf = Buffer.alloc(8);
+  buf.write(magic, 0, "latin1");
+  buf.writeUInt32LE(count, 4);
+  return buf;
+}
+
+test("readRecordCount reads the count from the header", async () => {
+  await withFile(Buffer.concat([header("LOG1", 3), Buffer.from("records")]), async (path) => {
+    assert.equal(await readRecordCount(path), 3);
+  });
+  await withFile(header("LOG1", 0xffffffff), async (path) => {
+    assert.equal(await readRecordCount(path), 0xffffffff);
+  });
+});
+
+test("readRecordCount returns null for other files", async () => {
+  await withFile(header("PNG!", 3), async (path) => assert.equal(await readRecordCount(path), null));
+  await withFile(Buffer.from("LOG1"), async (path) => assert.equal(await readRecordCount(path), null));
+});
```
