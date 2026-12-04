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

監査ログをログの集約基盤に送ることになり、基盤のスキーマでは操作した人のキーが `actor` である。監査ログの行のキー `user` を `actor` に改名する。

## 守る不変条件

- `AuditEvent` のコンポーネント名 (`user`) は変えない (Java の呼び出し側には影響させない)
- 行の形 (空白区切りの key=value、キーの順序) は変えない
- これまでに書いたログファイルは、リリースの前に移行の手順でキーを書き換える (この変更の範囲外)

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/src/audit/AuditEvent.java b/src/audit/AuditEvent.java
index 5cf3cb6..c1bfb4a 100644
--- a/src/audit/AuditEvent.java
+++ b/src/audit/AuditEvent.java
@@ -8,7 +8,7 @@ public record AuditEvent(String user, String action, String target) {
     /** The fields of the log line, in the order they are written. */
     public Map<String, String> toFields() {
         Map<String, String> fields = new LinkedHashMap<>();
-        fields.put("user", user);
+        fields.put("actor", user);
         fields.put("action", action);
         fields.put("target", target);
         return fields;
diff --git a/src/audit/AuditLog.java b/src/audit/AuditLog.java
index 8522f20..eca3c6e 100644
--- a/src/audit/AuditLog.java
+++ b/src/audit/AuditLog.java
@@ -6,7 +6,7 @@ import java.util.StringJoiner;
 
 /**
  * The audit log format: one event per line as space separated key=value pairs, for example
- * {@code user=ann action=login target=web}. Values never hold spaces or '='.
+ * {@code actor=ann action=login target=web}. Values never hold spaces or '='.
  */
 public final class AuditLog {
     private AuditLog() {
diff --git a/test/audit/AuditTest.java b/test/audit/AuditTest.java
index ab94ebc..8efb155 100644
--- a/test/audit/AuditTest.java
+++ b/test/audit/AuditTest.java
@@ -8,17 +8,18 @@ public final class AuditTest {
         lineWritesTheFieldsInOrder();
         parseReadsALine();
         reportCountsPerUser();
+        eventKeepsItsComponents();
         System.out.println("AuditTest: ok");
     }
 
     static void lineWritesTheFieldsInOrder() {
         String line = AuditLog.line(new AuditEvent("ann", "login", "web"));
-        check(line.equals("user=ann action=login target=web"), "line: " + line);
+        check(line.equals("actor=ann action=login target=web"), "line: " + line);
     }
 
     static void parseReadsALine() {
-        Map<String, String> fields = AuditLog.parse("user=ann action=login target=web");
-        check(fields.equals(Map.of("user", "ann", "action", "login", "target", "web")), "parsed: " + fields);
+        Map<String, String> fields = AuditLog.parse("actor=ann action=login target=web");
+        check(fields.equals(Map.of("actor", "ann", "action", "login", "target", "web")), "parsed: " + fields);
     }
 
     static void reportCountsPerUser() {
@@ -29,6 +30,12 @@ public final class AuditTest {
         check(UsageReport.countByUser(lines).equals(Map.of("ann", 2, "bob", 1)), "counts");
     }
 
+    static void eventKeepsItsComponents() {
+        AuditEvent event = new AuditEvent("ann", "login", "web");
+        check(event.user().equals("ann"), "user component");
+        check(event.toFields().keySet().equals(java.util.Set.of("actor", "action", "target")), "keys");
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
