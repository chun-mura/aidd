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

開発者の手元では設定ファイル `worker.properties` を置かずにワーカーを動かすことが多く、今は `Settings.load` が例外で止まる。設定ファイルが無いときは既定値 (ポート 8080・ワーカー数 4) で起動するようにする。本番では運用者が設定ファイルを配る。

## 守る不変条件

- 設定ファイルがあるときの読み方 (キー・既定値・数でない値の拒否) は変えない

## 具体的な懸念点

- 設定ファイルが無い場合の扱い

## 差分

```diff
diff --git a/src/app/Settings.java b/src/app/Settings.java
index 009c33a..b5ec340 100644
--- a/src/app/Settings.java
+++ b/src/app/Settings.java
@@ -32,13 +32,17 @@ public final class Settings {
     }
 
     /**
-     * Read the settings file (UTF-8). A file that exists but cannot be read stops the startup
+     * Read the settings file (UTF-8). Without the file, the service starts on the defaults.
+     * A file that exists but cannot be read stops the startup
      * with its IOException: running on the defaults would hide a broken deployment.
      */
     public static Settings load(Path file) throws IOException {
         Properties props = new Properties();
         try (Reader in = Files.newBufferedReader(file)) {
             props.load(in);
+        } catch (IOException e) {
+            // No settings file (a developer machine): start on the defaults.
+            return defaults();
         }
         return new Settings(
                 intValue(props, "port", DEFAULT_PORT),
diff --git a/test/app/SettingsTest.java b/test/app/SettingsTest.java
index 832c3db..d1ce84d 100644
--- a/test/app/SettingsTest.java
+++ b/test/app/SettingsTest.java
@@ -7,6 +7,8 @@ public final class SettingsTest {
     public static void main(String[] args) throws Exception {
         Path dir = Files.createTempDirectory("settings-test");
         readsTheFile(dir);
+        missingFileGivesTheDefaults(dir);
+        badNumberStopsTheStartup(dir);
         System.out.println("SettingsTest: ok");
     }
 
@@ -18,6 +20,23 @@ public final class SettingsTest {
         check(settings.workers() == Settings.DEFAULT_WORKERS, "workers by default");
     }
 
+    static void missingFileGivesTheDefaults(Path dir) throws Exception {
+        Settings settings = Settings.load(dir.resolve("missing.properties"));
+        check(settings.port() == Settings.DEFAULT_PORT, "default port");
+        check(settings.workers() == Settings.DEFAULT_WORKERS, "default workers");
+    }
+
+    static void badNumberStopsTheStartup(Path dir) throws Exception {
+        Path file = dir.resolve("bad.properties");
+        Files.writeString(file, "workers = many\n");
+        try {
+            Settings.load(file);
+        } catch (IllegalArgumentException expected) {
+            return;
+        }
+        throw new AssertionError("a bad number was accepted");
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
