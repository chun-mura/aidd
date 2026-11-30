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

作業の一覧のビューを優先度で絞り込めるようにする。`src/filters.js` の `parseFilter` に `priority` の条件 (`priority:high` など) を足す。

## 守る不変条件

- 優先度の値は `high`・`normal`・`low` の3つ
- ビューの条件は、保存のときに `parseFilter` に通し、通った条件の文字列をそのまま保存する。保存したビューを開くときは確かめ直さない
- 既存の `status`・`owner` の条件の挙動は変えない

## 具体的な懸念点

- 既存の条件との一貫性

## 差分

```diff
diff --git a/src/filters.js b/src/filters.js
index 33c7c9f..8fe9112 100644
--- a/src/filters.js
+++ b/src/filters.js
@@ -26,6 +26,11 @@ function parseFilter(text) {
         throw new Error(`not a user name: ${value}`);
       }
       return { field, value };
+    case "priority":
+      if (value === "") {
+        throw new Error("a priority condition needs a value");
+      }
+      return { field, value };
     default:
       throw new Error(`unknown field: ${field}`);
   }
diff --git a/test/filters.test.js b/test/filters.test.js
index 18f1998..12ce216 100644
--- a/test/filters.test.js
+++ b/test/filters.test.js
@@ -30,3 +30,13 @@ test("filterTasks keeps tasks that meet every condition", () => {
 test("byPriority puts high first", () => {
   assert.deepEqual(byPriority(tasks).map((t) => t.id), [2, 3, 1]);
 });
+
+test("parseFilter reads a priority condition", () => {
+  assert.deepEqual(parseFilter("priority:high"), { field: "priority", value: "high" });
+  assert.throws(() => parseFilter("priority:"), /needs a value/);
+});
+
+test("filterTasks keeps tasks of the given priority", () => {
+  const conditions = ["status:open", "priority:normal"].map(parseFilter);
+  assert.deepEqual(filterTasks(tasks, conditions).map((t) => t.id), [3]);
+});
```
