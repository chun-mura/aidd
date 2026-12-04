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

店舗の設定画面のフォームが送る営業時間の文字列 (例 `09:30-18:00`) を読む `OpeningHours.Parse` を足す。

## 守る不変条件

- 書式は `HH:mm-HH:mm` (24時間制、時・分とも2桁) だけ。それ以外は `FormatException` で拒否する
- 閉店は開店より後。店舗はどれも深夜0時より前に閉まるので、0時をまたぐ営業と `24:00` は扱わない
- フォームは店舗の地域の言語で表示されるが、送る文字列の書式は地域によらず同じ

## 具体的な懸念点

- 書式の外の文字列の扱い

## 差分

```diff
diff --git a/src/Stores/OpeningHours.cs b/src/Stores/OpeningHours.cs
index 47d31ef..aded320 100644
--- a/src/Stores/OpeningHours.cs
+++ b/src/Stores/OpeningHours.cs
@@ -23,6 +23,28 @@ public sealed record OpeningHours
     /// <summary>Open from the opening minute up to, but not including, the closing minute.</summary>
     public bool IsOpenAt(TimeOnly time) => time >= Opens && time < Closes;
 
+    /// <summary>
+    /// Read the hours as the store settings form writes them: "HH:mm-HH:mm" on the 24-hour
+    /// clock with two digits each, for example "09:30-18:00". Anything else is refused with a
+    /// FormatException.
+    /// </summary>
+    public static OpeningHours Parse(string text)
+    {
+        ArgumentNullException.ThrowIfNull(text);
+        var parts = text.Split('-');
+        if (parts.Length != 2
+            || !TimeOnly.TryParseExact(parts[0], "HH:mm", CultureInfo.InvariantCulture, DateTimeStyles.None, out var opens)
+            || !TimeOnly.TryParseExact(parts[1], "HH:mm", CultureInfo.InvariantCulture, DateTimeStyles.None, out var closes))
+        {
+            throw new FormatException($"opening hours are not HH:mm-HH:mm: '{text}'");
+        }
+        if (closes <= opens)
+        {
+            throw new FormatException($"the store closes before it opens: '{text}'");
+        }
+        return new OpeningHours(opens, closes);
+    }
+
     public override string ToString() =>
         $"{Opens.ToString("HH:mm", CultureInfo.InvariantCulture)}-{Closes.ToString("HH:mm", CultureInfo.InvariantCulture)}";
 }
diff --git a/test/Stores/OpeningHoursTest.cs b/test/Stores/OpeningHoursTest.cs
index 5bd952d..ca94477 100644
--- a/test/Stores/OpeningHoursTest.cs
+++ b/test/Stores/OpeningHoursTest.cs
@@ -8,6 +8,8 @@ public static class OpeningHoursTest
     {
         IsOpenBetweenTheTimes();
         RefusesClosingBeforeOpening();
+        ParsesTheFormText();
+        RefusesOtherText();
         Console.WriteLine("OpeningHoursTest: ok");
     }
 
@@ -32,6 +34,29 @@ public static class OpeningHoursTest
         throw new Exception("closing before opening was accepted");
     }
 
+    static void ParsesTheFormText()
+    {
+        var hours = OpeningHours.Parse("09:30-18:00");
+        Check(hours.Opens == new TimeOnly(9, 30) && hours.Closes == new TimeOnly(18, 0), "parsed");
+        Check(OpeningHours.Parse(hours.ToString()) == hours, "round trip");
+    }
+
+    static void RefusesOtherText()
+    {
+        foreach (var text in new[] { "", "9:30-18:00", "09:30-24:00", " 09:30-18:00", "09:30-18:00-20:00", "18:00-09:30", "09:30-09:30" })
+        {
+            try
+            {
+                OpeningHours.Parse(text);
+            }
+            catch (FormatException)
+            {
+                continue;
+            }
+            throw new Exception($"accepted '{text}'");
+        }
+    }
+
     static void Check(bool ok, string what)
     {
         if (!ok)
```
