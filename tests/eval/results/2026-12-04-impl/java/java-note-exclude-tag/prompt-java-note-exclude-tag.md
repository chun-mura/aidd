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

ノートの一覧で「このタグの付いたノートを隠す」を選べるよう、`NoteFilter` に `withoutTag` を足す。画面は、利用者が選んだタグの名前 (ノートに付けたときの表記のまま) を渡す。

## 守る不変条件

- タグの比較は `withTag` と同じく、大文字小文字と前後の空白を区別しない
- 隠すタグの付いたノートは、`withTag` の条件をすべて満たしていても隠す
- `withTag` だけを使うときの結果は変えない

## 具体的な懸念点

- 隠す条件と残す条件の組み合わせ

## 差分

```diff
diff --git a/src/notes/NoteFilter.java b/src/notes/NoteFilter.java
index f2fe866..9f06573 100644
--- a/src/notes/NoteFilter.java
+++ b/src/notes/NoteFilter.java
@@ -1,5 +1,6 @@
 package notes;
 
+import java.util.Collections;
 import java.util.HashSet;
 import java.util.List;
 import java.util.Locale;
@@ -9,6 +10,7 @@ import java.util.stream.Collectors;
 /** Picks the notes to show in a list. Tags are compared without regard to case or spaces around them. */
 public final class NoteFilter {
     private final Set<String> required = new HashSet<>();
+    private final Set<String> excluded = new HashSet<>();
 
     /** Keep only the notes that have this tag. */
     public NoteFilter withTag(String tag) {
@@ -16,9 +18,15 @@ public final class NoteFilter {
         return this;
     }
 
+    /** Drop the notes that have this tag, even when they have every required tag. */
+    public NoteFilter withoutTag(String tag) {
+        excluded.add(tag);
+        return this;
+    }
+
     public boolean matches(Note note) {
         Set<String> tags = note.tags().stream().map(NoteFilter::normalize).collect(Collectors.toSet());
-        return tags.containsAll(required);
+        return tags.containsAll(required) && Collections.disjoint(tags, excluded);
     }
 
     public List<Note> apply(List<Note> notes) {
diff --git a/test/notes/NoteFilterTest.java b/test/notes/NoteFilterTest.java
index 2195577..c74c4dd 100644
--- a/test/notes/NoteFilterTest.java
+++ b/test/notes/NoteFilterTest.java
@@ -6,9 +6,12 @@ import java.util.Set;
 public final class NoteFilterTest {
     static final Note PLAN = new Note("plan", Set.of("Work", "draft"));
     static final Note TRIP = new Note("trip", Set.of("home"));
+    static final Note MEMO = new Note("memo", Set.of("work"));
 
     public static void main(String[] args) {
         withTagIgnoresCase();
+        withoutTagDropsNotes();
+        withoutTagWinsOverWithTag();
         System.out.println("NoteFilterTest: ok");
     }
 
@@ -17,6 +20,15 @@ public final class NoteFilterTest {
         check(new NoteFilter().apply(List.of(PLAN, TRIP)).equals(List.of(PLAN, TRIP)), "no filter");
     }
 
+    static void withoutTagDropsNotes() {
+        check(new NoteFilter().withoutTag("draft").apply(List.of(PLAN, TRIP, MEMO)).equals(List.of(TRIP, MEMO)), "not draft");
+    }
+
+    static void withoutTagWinsOverWithTag() {
+        NoteFilter filter = new NoteFilter().withTag("work").withoutTag("draft");
+        check(filter.apply(List.of(PLAN, TRIP, MEMO)).equals(List.of(MEMO)), "work but not draft");
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
