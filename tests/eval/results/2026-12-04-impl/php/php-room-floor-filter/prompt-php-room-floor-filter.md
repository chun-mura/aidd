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

フロント係の空室検索で、部屋を階で絞り込めるようにする (`?floor=2`)。検索フォームの階のメニューの「すべての階」は空の値 (`floor=`) を送るので、そのときは絞り込まない。

## 守る不変条件

- クエリの値は `$_GET` と同じく文字列で届く
- 既存のベッド数の絞り込み (`beds`) と組み合わせられる。結果は受け取った部屋の順のまま

## 具体的な懸念点

- 階の値の扱い

## 差分

```diff
diff --git a/src/Hotel/RoomSearch.php b/src/Hotel/RoomSearch.php
index ee419e1..9abc46c 100644
--- a/src/Hotel/RoomSearch.php
+++ b/src/Hotel/RoomSearch.php
@@ -8,7 +8,7 @@ final class RoomSearch
 {
     /**
      * Filter the free rooms by the front desk's search form. The values arrive as strings, as
-     * in $_GET.
+     * in $_GET. The floor menu sends an empty value for "all floors".
      *
      * @param list<Room> $rooms
      * @param array<string, string> $query
@@ -20,6 +20,10 @@ final class RoomSearch
             $beds = (int) $query['beds'];
             $rooms = array_filter($rooms, static fn (Room $room): bool => $room->beds >= $beds);
         }
+        if (!empty($query['floor'])) {
+            $floor = (int) $query['floor'];
+            $rooms = array_filter($rooms, static fn (Room $room): bool => $room->floor === $floor);
+        }
         return array_values($rooms);
     }
 }
diff --git a/tests/RoomSearchTest.php b/tests/RoomSearchTest.php
index 7589a94..ea206ed 100644
--- a/tests/RoomSearchTest.php
+++ b/tests/RoomSearchTest.php
@@ -27,5 +27,9 @@ $search = new RoomSearch();
 
 check(numbers($search->filter($rooms, [])) === ['014', '105', '203', '208'], 'no filter');
 check(numbers($search->filter($rooms, ['beds' => '2'])) === ['014', '203', '208'], 'two beds or more');
+check(numbers($search->filter($rooms, ['floor' => '2'])) === ['203', '208'], 'the second floor');
+check(numbers($search->filter($rooms, ['floor' => ''])) === ['014', '105', '203', '208'], 'all floors');
+check(numbers($search->filter($rooms, ['floor' => '1', 'beds' => '2'])) === [], 'both filters');
+check(numbers($search->filter($rooms, ['floor' => '2', 'beds' => '3'])) === ['203'], 'both filters match');
 
 echo "RoomSearchTest: ok\n";
```
