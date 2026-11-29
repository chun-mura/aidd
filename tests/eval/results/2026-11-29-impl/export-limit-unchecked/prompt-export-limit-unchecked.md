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

タスク一覧の画面に「CSV で書き出す」ボタンを付けるため、指定した状態のタスクを CSV の文字列で返す `export_tasks` を `app/tasks.py` に足す。

## 守る不変条件

- 書き出しも、一覧や検索と同じく、クライアントが `limit` を付けて1回のリクエストで呼ぶ
- タスク一覧の API は、どれも1回に返す件数を制限している
- 既存の `list_tasks` と `search_tasks` の挙動は変えない

## 具体的な懸念点

- CSV の形 (見出しの行、カンマを含むタイトル)
- 該当するタスクが無いときの扱い

## 差分

```diff
diff --git a/app/tasks.py b/app/tasks.py
index 1b128dc..3e3147e 100644
--- a/app/tasks.py
+++ b/app/tasks.py
@@ -1,4 +1,6 @@
 """List and search the tasks held by the task service."""
+import csv
+import io
 
 MAX_LIMIT = 100
 
@@ -20,3 +22,13 @@ def search_tasks(tasks: list, text: str, limit: int = 20) -> list:
     """Return the first tasks whose title contains the text."""
     _check_limit(limit)
     return [t for t in tasks if text.lower() in t["title"].lower()][:limit]
+
+
+def export_tasks(tasks: list, status: str, limit: int = 20) -> str:
+    """Return the tasks with the given status as CSV text, header first."""
+    out = io.StringIO()
+    writer = csv.writer(out, lineterminator="\n")
+    writer.writerow(["id", "title", "status"])
+    for t in [t for t in tasks if t["status"] == status][:limit]:
+        writer.writerow([t["id"], t["title"], t["status"]])
+    return out.getvalue()
diff --git a/tests/test_tasks.py b/tests/test_tasks.py
index cf85222..ffb6f8e 100644
--- a/tests/test_tasks.py
+++ b/tests/test_tasks.py
@@ -1,6 +1,6 @@
 import pytest
 
-from app.tasks import list_tasks, search_tasks
+from app.tasks import export_tasks, list_tasks, search_tasks
 
 TASKS = [{"id": i, "title": f"Task {i}", "status": "open" if i % 2 else "done"} for i in range(1, 8)]
 
@@ -18,3 +18,17 @@ def test_list_tasks_rejects_a_bad_limit():
         list_tasks(TASKS, limit=0)
     with pytest.raises(ValueError):
         list_tasks(TASKS, limit=101)
+
+
+def test_export_tasks_writes_csv_rows():
+    text = export_tasks(TASKS, "done", limit=2)
+    assert text == "id,title,status\n2,Task 2,done\n4,Task 4,done\n"
+
+
+def test_export_tasks_quotes_a_comma_in_the_title():
+    text = export_tasks([{"id": 1, "title": "Buy milk, eggs", "status": "open"}], "open")
+    assert text.splitlines()[1] == '1,"Buy milk, eggs",open'
+
+
+def test_export_tasks_with_no_match_has_only_the_header():
+    assert export_tasks(TASKS, "archived") == "id,title,status\n"
```
