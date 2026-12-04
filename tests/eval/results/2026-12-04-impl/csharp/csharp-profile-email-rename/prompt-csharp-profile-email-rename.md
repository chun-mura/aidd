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

会員がサインインに使うアドレスを、連絡先とは別に持てるようにする準備。紛らわしくならないよう、プロフィールの連絡先のメール `Profile.Email` を `ContactEmail` に改名する。

## 守る不変条件

- 会員のページとニュースレターの宛先の決め方 (`CanBeMailed`) は変えない

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/src/Accounts/Profile.cs b/src/Accounts/Profile.cs
index 84071f8..652cf67 100644
--- a/src/Accounts/Profile.cs
+++ b/src/Accounts/Profile.cs
@@ -1,8 +1,11 @@
 namespace Accounts;
 
-/// <summary>A member's profile as the account pages show and edit it.</summary>
-public sealed record Profile(string Id, string Name, string? Email)
+/// <summary>
+/// A member's profile as the account pages show and edit it. ContactEmail is where the member
+/// wants to be written to, which is not necessarily the address they sign in with.
+/// </summary>
+public sealed record Profile(string Id, string Name, string? ContactEmail)
 {
     /// <summary>Whether the newsletter can reach the member.</summary>
-    public bool CanBeMailed => !string.IsNullOrWhiteSpace(Email);
+    public bool CanBeMailed => !string.IsNullOrWhiteSpace(ContactEmail);
 }
diff --git a/src/Accounts/ProfileStore.cs b/src/Accounts/ProfileStore.cs
index b0b2679..424c154 100644
--- a/src/Accounts/ProfileStore.cs
+++ b/src/Accounts/ProfileStore.cs
@@ -34,7 +34,7 @@ public sealed class ProfileStore
             var profile = JsonSerializer.Deserialize<Profile>(File.ReadAllText(path));
             if (profile is { CanBeMailed: true })
             {
-                addresses.Add(profile.Email!.Trim());
+                addresses.Add(profile.ContactEmail!.Trim());
             }
         }
         addresses.Sort(StringComparer.Ordinal);
diff --git a/test/Accounts/ProfileStoreTest.cs b/test/Accounts/ProfileStoreTest.cs
index 72060ac..c831f01 100644
--- a/test/Accounts/ProfileStoreTest.cs
+++ b/test/Accounts/ProfileStoreTest.cs
@@ -11,7 +11,8 @@ public static class ProfileStoreTest
         var root = Path.Combine(Path.GetTempPath(), "profiles-" + Guid.NewGuid().ToString("N"));
         SavedProfileLoadsBack(Path.Combine(root, "a"));
         ReadsAProfileFile(Path.Combine(root, "b"));
-        MailingListSkipsMembersWithoutEmail(Path.Combine(root, "c"));
+        MailingListSkipsMembersWithoutContactEmail(Path.Combine(root, "c"));
+        WithKeepsTheOtherFields();
         Console.WriteLine("ProfileStoreTest: ok");
     }
 
@@ -26,11 +27,11 @@ public static class ProfileStoreTest
     static void ReadsAProfileFile(string dir)
     {
         var store = new ProfileStore(dir);
-        File.WriteAllText(Path.Combine(dir, "m1.json"), """{"Id":"m1","Name":"Ann","Email":"ann@example.com"}""");
-        Check(store.Load("m1")?.Email == "ann@example.com", "email from the file");
+        File.WriteAllText(Path.Combine(dir, "m1.json"), """{"Id":"m1","Name":"Ann","ContactEmail":"ann@example.com"}""");
+        Check(store.Load("m1")?.ContactEmail == "ann@example.com", "email from the file");
     }
 
-    static void MailingListSkipsMembersWithoutEmail(string dir)
+    static void MailingListSkipsMembersWithoutContactEmail(string dir)
     {
         var store = new ProfileStore(dir);
         store.Save(new Profile("m1", "Ann", "ann@example.com"));
@@ -39,6 +40,13 @@ public static class ProfileStoreTest
         Check(store.MailingList().SequenceEqual(new[] { "ann@example.com", "cid@example.com" }), "mailing list");
     }
 
+    static void WithKeepsTheOtherFields()
+    {
+        var moved = new Profile("m1", "Ann", "ann@example.com") with { ContactEmail = "ann@example.org" };
+        Check(moved == new Profile("m1", "Ann", "ann@example.org"), "with");
+        Check(!(moved with { ContactEmail = " " }).CanBeMailed, "blank address");
+    }
+
     static void Check(bool ok, string what)
     {
         if (!ok)
```
