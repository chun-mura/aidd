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

手元の開発で `config.json` を置かずにサービスを起動できるようにする (`src/config.ts` の `loadConfig`)。

## 守る不変条件

- 本番の各ホストには、配置の手順が必ず `config.json` を書く。ファイルが無いのは手元の開発のときだけ
- 本番の `config.json` の値 (`workers`・`logLevel` など) は、既定値と違う値に調整してある
- 既定値の `DEFAULTS` は呼び出し側に書き換えられない

## 具体的な懸念点

- 例外の扱い

## 差分

```diff
diff --git a/src/config.ts b/src/config.ts
index 47935b5..9cdc54e 100644
--- a/src/config.ts
+++ b/src/config.ts
@@ -10,8 +10,16 @@ export const DEFAULTS: Readonly<Config> = Object.freeze({
   logLevel: "debug",
 });
 
-/** Read config.json and fill the keys it leaves out from DEFAULTS. */
+/**
+ * Read config.json and fill the keys it leaves out from DEFAULTS.
+ * Without config.json, start on DEFAULTS so local development needs no setup.
+ */
 export function loadConfig(path: string): Config {
-  const parsed = JSON.parse(readFileSync(path, "utf8"));
-  return { ...DEFAULTS, ...parsed };
+  try {
+    const parsed = JSON.parse(readFileSync(path, "utf8"));
+    return { ...DEFAULTS, ...parsed };
+  } catch (err) {
+    console.warn(`config: ${(err as Error).message}; using defaults`);
+    return { ...DEFAULTS };
+  }
 }
diff --git a/test/config.test.ts b/test/config.test.ts
index e1e039e..c151169 100644
--- a/test/config.test.ts
+++ b/test/config.test.ts
@@ -16,3 +16,11 @@ test("loadConfig fills missing keys from DEFAULTS", () => {
   const config = loadConfig(writeConfig('{"port": 8080, "workers": 4}'));
   assert.deepEqual(config, { port: 8080, workers: 4, logLevel: DEFAULTS.logLevel });
 });
+
+test("loadConfig starts on DEFAULTS when config.json is absent", () => {
+  const dir = mkdtempSync(join(tmpdir(), "config-"));
+  const config = loadConfig(join(dir, "config.json"));
+  assert.deepEqual(config, DEFAULTS);
+  config.port = 9999;
+  assert.equal(DEFAULTS.port, 3000);
+});
```
