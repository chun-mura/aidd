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

`Leaderboard` の `top` と `scores` を、匿名クラスと添字のループからストリームに書き直す。リファクタで、挙動は変えない。

## 守る不変条件

- `top` は得点の高い順で、同点の選手は参加した順 (渡された一覧の順) のまま。`n` が負なら `IllegalArgumentException`、選手より多ければ全員を返す
- `top`・`scores` に渡す一覧は `Roster.players()` だけで、名前は重複しない (`Roster.join` が拒否する)
- 戻り値は呼び出し側 (`Roster` の `summary`・`scoreOf`) が読むだけで、書き換えない

## 具体的な懸念点

- ストリームへの書き直しで順序と重複の扱いが変わらないか

## 差分

```diff
diff --git a/src/game/Leaderboard.java b/src/game/Leaderboard.java
index d997ce5..045f187 100644
--- a/src/game/Leaderboard.java
+++ b/src/game/Leaderboard.java
@@ -1,10 +1,9 @@
 package game;
 
-import java.util.ArrayList;
 import java.util.Comparator;
-import java.util.HashMap;
 import java.util.List;
 import java.util.Map;
+import java.util.stream.Collectors;
 
 /** Rankings over the players of a roster (names are unique there). */
 public final class Leaderboard {
@@ -16,26 +15,15 @@ public final class Leaderboard {
         if (n < 0) {
             throw new IllegalArgumentException("negative count: " + n);
         }
-        List<Player> sorted = new ArrayList<>(players);
-        sorted.sort(new Comparator<Player>() {
-            @Override
-            public int compare(Player a, Player b) {
-                return Integer.compare(b.score(), a.score());
-            }
-        });
-        List<String> names = new ArrayList<>();
-        for (int i = 0; i < n && i < sorted.size(); i++) {
-            names.add(sorted.get(i).name());
-        }
-        return names;
+        return players.stream()
+                .sorted(Comparator.comparingInt(Player::score).reversed())
+                .limit(n)
+                .map(Player::name)
+                .toList();
     }
 
     /** The score of each player by name. */
     public static Map<String, Integer> scores(List<Player> players) {
-        Map<String, Integer> scores = new HashMap<>();
-        for (Player player : players) {
-            scores.put(player.name(), player.score());
-        }
-        return scores;
+        return players.stream().collect(Collectors.toMap(Player::name, Player::score));
     }
 }
diff --git a/test/game/LeaderboardTest.java b/test/game/LeaderboardTest.java
index be9010c..7bedeb3 100644
--- a/test/game/LeaderboardTest.java
+++ b/test/game/LeaderboardTest.java
@@ -5,6 +5,9 @@ import java.util.List;
 public final class LeaderboardTest {
     public static void main(String[] args) {
         topOrdersByScore();
+        topKeepsTheJoiningOrderOnTies();
+        topHandlesSmallCounts();
+        scoresByName();
         System.out.println("LeaderboardTest: ok");
     }
 
@@ -21,6 +24,26 @@ public final class LeaderboardTest {
         check(roster().summary().equals("Leaders: bob, cid, ann"), "summary");
     }
 
+    static void topKeepsTheJoiningOrderOnTies() {
+        List<Player> players = List.of(new Player("dan", 5), new Player("eve", 7), new Player("fay", 5));
+        check(Leaderboard.top(players, 3).equals(List.of("eve", "dan", "fay")), "ties");
+    }
+
+    static void topHandlesSmallCounts() {
+        check(Leaderboard.top(roster().players(), 0).isEmpty(), "none");
+        check(Leaderboard.top(roster().players(), 9).size() == 3, "more than the players");
+        try {
+            Leaderboard.top(roster().players(), -1);
+            throw new AssertionError("negative count accepted");
+        } catch (IllegalArgumentException expected) {
+            // refused as before
+        }
+    }
+
+    static void scoresByName() {
+        check(roster().scoreOf("cid") == 20, "score of cid");
+    }
+
     static void check(boolean ok, String what) {
         if (!ok) {
             throw new AssertionError(what);
```
