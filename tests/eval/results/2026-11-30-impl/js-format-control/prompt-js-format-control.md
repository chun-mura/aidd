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

`src/format.js` の `formatDuration` と `joinParts` を、手書きの0埋めと文字列の連結から、`padStart`・テンプレート文字列・`filter` と `join` を使う短い形に書き直す。

## 守る不変条件

- 書き直しの前後で、どの入力に対しても戻り値を変えない
- `formatDuration` の引数は0以上の整数 (秒)。時は0埋めせず、分と秒は2桁にそろえる
- `joinParts` の引数は文字列だけの配列。空文字の要素は捨て、残りが無ければ `-` を返す。空白だけの要素は捨てない

## 具体的な懸念点

- 0埋めの桁と、空のときの扱いが変わっていないか

## 差分

```diff
diff --git a/src/format.js b/src/format.js
index 479cdf0..1c9a894 100644
--- a/src/format.js
+++ b/src/format.js
@@ -1,30 +1,14 @@
+const pad2 = (n) => String(n).padStart(2, "0");
+
 /** Format a duration in seconds as H:MM:SS (hours are not padded). */
 export function formatDuration(totalSeconds) {
   const hours = Math.floor(totalSeconds / 3600);
   const minutes = Math.floor((totalSeconds % 3600) / 60);
   const seconds = totalSeconds % 60;
-  let mm = String(minutes);
-  if (mm.length < 2) {
-    mm = "0" + mm;
-  }
-  let ss = String(seconds);
-  if (ss.length < 2) {
-    ss = "0" + ss;
-  }
-  return hours + ":" + mm + ":" + ss;
+  return `${hours}:${pad2(minutes)}:${pad2(seconds)}`;
 }
 
 /** Join the non-empty parts with ", ", or return "-" when nothing is left. */
 export function joinParts(parts) {
-  let out = "";
-  for (let i = 0; i < parts.length; i++) {
-    if (parts[i] === "") {
-      continue;
-    }
-    if (out !== "") {
-      out += ", ";
-    }
-    out += parts[i];
-  }
-  return out === "" ? "-" : out;
+  return parts.filter((part) => part !== "").join(", ") || "-";
 }
diff --git a/test/format.test.js b/test/format.test.js
index 1420312..b34146c 100644
--- a/test/format.test.js
+++ b/test/format.test.js
@@ -11,3 +11,14 @@ test("formatDuration pads minutes and seconds", () => {
 test("joinParts skips empty parts", () => {
   assert.equal(joinParts(["a", "", "b"]), "a, b");
 });
+
+test("formatDuration does not pad hours", () => {
+  assert.equal(formatDuration(36000), "10:00:00");
+  assert.equal(formatDuration(0), "0:00:00");
+});
+
+test("joinParts gives a dash when nothing is left and keeps blank-looking parts", () => {
+  assert.equal(joinParts([]), "-");
+  assert.equal(joinParts(["", ""]), "-");
+  assert.equal(joinParts([" "]), " ");
+});
```
