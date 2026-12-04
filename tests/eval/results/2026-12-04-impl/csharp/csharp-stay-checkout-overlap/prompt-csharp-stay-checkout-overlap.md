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

同じ部屋に日程の重なる予約を入れられてしまい、当日になってダブルブッキングが見つかることがあった。`RoomCalendar.Book` で、すでに入っている予約と重なる滞在を拒否する。

## 守る不変条件

- 滞在は、チェックインの日の夜からチェックアウトの日の前の夜まで。チェックアウトの日には、同じ部屋に次の客がチェックインできる
- 重なる予約は `InvalidOperationException` で拒否し、予約の一覧に加えない (受付の画面がこの例外のメッセージを表示する)
- 予約は受付の1つの処理が順に行う (`Book` を同時に呼ぶことはない)

## 具体的な懸念点

- 重なりの判定

## 差分

```diff
diff --git a/src/Hotel/RoomCalendar.cs b/src/Hotel/RoomCalendar.cs
index 0ac668b..d052601 100644
--- a/src/Hotel/RoomCalendar.cs
+++ b/src/Hotel/RoomCalendar.cs
@@ -17,9 +17,18 @@ public sealed class RoomCalendar
 
     public IReadOnlyList<Stay> Stays => _stays;
 
+    /// <summary>Book the stay, refusing it when the room is already taken.</summary>
     public void Book(Stay stay)
     {
         ArgumentNullException.ThrowIfNull(stay);
+        foreach (var booked in _stays)
+        {
+            if (booked.Overlaps(stay))
+            {
+                throw new InvalidOperationException(
+                    $"room {Room} is taken by {booked.Guest} from {booked.CheckIn:yyyy-MM-dd} to {booked.CheckOut:yyyy-MM-dd}");
+            }
+        }
         _stays.Add(stay);
     }
 
diff --git a/src/Hotel/Stay.cs b/src/Hotel/Stay.cs
index 6aa5b59..8167808 100644
--- a/src/Hotel/Stay.cs
+++ b/src/Hotel/Stay.cs
@@ -28,4 +28,8 @@ public sealed class Stay
 
     /// <summary>The nights charged: the guest sleeps from check-in to the night before check-out.</summary>
     public int Nights => CheckOut.DayNumber - CheckIn.DayNumber;
+
+    /// <summary>Whether the two stays need the room on the same day.</summary>
+    public bool Overlaps(Stay other) =>
+        CheckIn <= other.CheckOut && other.CheckIn <= CheckOut;
 }
diff --git a/test/Hotel/RoomCalendarTest.cs b/test/Hotel/RoomCalendarTest.cs
index de980c4..d921d6b 100644
--- a/test/Hotel/RoomCalendarTest.cs
+++ b/test/Hotel/RoomCalendarTest.cs
@@ -8,6 +8,8 @@ public static class RoomCalendarTest
     {
         CountsTheNights();
         RefusesAStayWithoutNights();
+        RefusesAnOverlappingStay();
+        AcceptsALaterStay();
         Console.WriteLine("RoomCalendarTest: ok");
     }
 
@@ -32,6 +34,30 @@ public static class RoomCalendarTest
         throw new Exception("a stay without nights was accepted");
     }
 
+    static void RefusesAnOverlappingStay()
+    {
+        var calendar = new RoomCalendar("101");
+        calendar.Book(new Stay("ann", new DateOnly(2026, 3, 1), new DateOnly(2026, 3, 5)));
+        try
+        {
+            calendar.Book(new Stay("bob", new DateOnly(2026, 3, 3), new DateOnly(2026, 3, 7)));
+        }
+        catch (InvalidOperationException)
+        {
+            Check(calendar.Stays.Count == 1, "the overlapping stay was not added");
+            return;
+        }
+        throw new Exception("an overlapping stay was accepted");
+    }
+
+    static void AcceptsALaterStay()
+    {
+        var calendar = new RoomCalendar("101");
+        calendar.Book(new Stay("ann", new DateOnly(2026, 3, 1), new DateOnly(2026, 3, 5)));
+        calendar.Book(new Stay("bob", new DateOnly(2026, 3, 8), new DateOnly(2026, 3, 9)));
+        Check(calendar.Stays.Count == 2, "both stays");
+    }
+
     static void Check(bool ok, string what)
     {
         if (!ok)
```
