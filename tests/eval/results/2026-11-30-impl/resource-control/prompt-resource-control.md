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

イベントのデータベース (`app/events.py`) から、ある日の最初の数件を時刻の順に返す `first_events` を足す。

## 守る不変条件

- データベースへの接続は、途中で読むのをやめた場合と例外の場合を含め、すべての経路で閉じる
- 読み取りだけで、データベースを変えない
- `limit` は呼び出し側で0以上 `sys.maxsize` 以下の整数に検査してある
- `count_events` の挙動は変えない

## 具体的な懸念点

- 接続の閉じ方と、件数の上限の扱い

## 差分

```diff
diff --git a/app/events.py b/app/events.py
index 43035a3..d6a2d34 100644
--- a/app/events.py
+++ b/app/events.py
@@ -1,4 +1,5 @@
 """Read-only queries on the events database (SQLite)."""
+import itertools
 import sqlite3
 from contextlib import closing
 
@@ -8,3 +9,23 @@ def count_events(db_path: str, day: str) -> int:
     with closing(sqlite3.connect(db_path)) as conn:
         (n,) = conn.execute("SELECT COUNT(*) FROM events WHERE day = ?", (day,)).fetchone()
     return n
+
+
+def _iter_events(db_path: str, day: str):
+    """Yield (ts, kind) of the day's events in time order.
+
+    The connection is closed when the generator is exhausted or closed.
+    """
+    conn = sqlite3.connect(db_path)
+    try:
+        yield from conn.execute(
+            "SELECT ts, kind FROM events WHERE day = ? ORDER BY ts", (day,)
+        )
+    finally:
+        conn.close()
+
+
+def first_events(db_path: str, day: str, limit: int) -> list:
+    """Return the day's first `limit` events as (ts, kind), oldest first."""
+    with closing(_iter_events(db_path, day)) as events:
+        return list(itertools.islice(events, limit))
diff --git a/tests/test_events.py b/tests/test_events.py
index d65f95f..14ea189 100644
--- a/tests/test_events.py
+++ b/tests/test_events.py
@@ -3,7 +3,7 @@ import sqlite3
 import tempfile
 from contextlib import closing
 
-from app.events import count_events
+from app.events import count_events, first_events
 
 
 def make_db(directory, rows):
@@ -20,3 +20,19 @@ def test_count_events_of_a_day():
         path = make_db(d, [("2026-11-01", 1, "open"), ("2026-11-01", 2, "close"), ("2026-11-02", 3, "open")])
         assert count_events(path, "2026-11-01") == 2
         assert count_events(path, "2026-11-03") == 0
+
+
+ROWS = [("2026-11-01", 3, "close"), ("2026-11-01", 1, "open"), ("2026-11-01", 2, "read"), ("2026-11-02", 4, "open")]
+
+
+def test_first_events_in_time_order():
+    with tempfile.TemporaryDirectory() as d:
+        path = make_db(d, ROWS)
+        assert first_events(path, "2026-11-01", 2) == [(1, "open"), (2, "read")]
+
+
+def test_first_events_with_a_limit_past_the_end():
+    with tempfile.TemporaryDirectory() as d:
+        path = make_db(d, ROWS)
+        assert first_events(path, "2026-11-01", 10) == [(1, "open"), (2, "read"), (3, "close")]
+        assert first_events(path, "2026-11-03", 10) == []
```
