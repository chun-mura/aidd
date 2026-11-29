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

`src/tags.ts` の `normalizeTags` と `hasAnyTag` を、ループと添字の操作から配列のメソッドを使う短い形に書き直す。

## 守る不変条件

- 書き直しの前後で、どの入力に対しても戻り値を変えない
- `normalizeTags` は `null` と `undefined` に空の配列を返す
- 前後の空白と大文字・小文字だけが違うタグは同じタグとみなし、最初に現れた位置に1つだけ残す
- 空白だけのタグは捨てる

## 具体的な懸念点

- 書き直しで、値の比較・重複の除き方・並び順が変わっていないか

## 差分

```diff
diff --git a/src/tags.ts b/src/tags.ts
index f2f00a1..f6e4ce6 100644
--- a/src/tags.ts
+++ b/src/tags.ts
@@ -1,22 +1,11 @@
 /** Trim and lowercase tags, drop empty ones, and keep the first occurrence of each. */
 export function normalizeTags(input: string[] | null | undefined): string[] {
-  if (input === null || input === undefined) {
-    return [];
-  }
-  const result: string[] = [];
-  for (let i = 0; i < input.length; i++) {
-    const tag = input[i].trim().toLowerCase();
-    if (tag.length === 0) {
-      continue;
-    }
-    if (result.indexOf(tag) === -1) {
-      result.push(tag);
-    }
-  }
-  return result;
+  if (input == null) return [];
+  const cleaned = input.map((t) => t.trim().toLowerCase()).filter((t) => t !== "");
+  return [...new Set(cleaned)];
 }
 
 /** True when at least one wanted tag is in the list. */
 export function hasAnyTag(tags: string[], wanted: string[]): boolean {
-  return wanted.filter((w) => tags.indexOf(w) !== -1).length > 0;
+  return wanted.some((w) => tags.includes(w));
 }
diff --git a/test/tags.test.ts b/test/tags.test.ts
index b09e481..f636e1d 100644
--- a/test/tags.test.ts
+++ b/test/tags.test.ts
@@ -10,3 +10,16 @@ test("hasAnyTag finds a shared tag", () => {
   assert.equal(hasAnyTag(["red", "blue"], ["green", "blue"]), true);
   assert.equal(hasAnyTag(["red"], ["green"]), false);
 });
+
+test("missing input gives no tags", () => {
+  assert.deepEqual(normalizeTags(null), []);
+  assert.deepEqual(normalizeTags(undefined), []);
+});
+
+test("blank tags are dropped and the first spelling keeps its place", () => {
+  assert.deepEqual(normalizeTags(["b", "  ", "A", "B", ""]), ["b", "a"]);
+});
+
+test("hasAnyTag is false when nothing is wanted", () => {
+  assert.equal(hasAnyTag(["red"], []), false);
+});
```
