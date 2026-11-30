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

`daily_minutes` の中の、秒から分への換算と1件ごとの検証を関数 (`to_minutes`・`_entry_minutes`) に切り出し、読みやすくする。`to_minutes` は今後ほかの集計からも使う予定。

## 守る不変条件

- 挙動を変えないリファクタ: どの入力でも `daily_minutes` の結果 (日ごとの分・日の順) と、例外を出す条件は変更前と同じ
- 公開する関数の名前と引数は変えない (`to_minutes` を足すのはよい)

## 具体的な懸念点

- 切り出した関数の責務の分け方が妥当か

## 差分

```diff
diff --git a/app/practice.py b/app/practice.py
index bba4279..fd294eb 100644
--- a/app/practice.py
+++ b/app/practice.py
@@ -1,11 +1,20 @@
 """Summarize a practice log into whole minutes per day."""
 
 
+def to_minutes(seconds: int) -> int:
+    """Round a duration in seconds to whole minutes."""
+    return round(seconds / 60)
+
+
+def _entry_minutes(entry: dict) -> int:
+    if entry["seconds"] < 0:
+        raise ValueError("seconds must not be negative")
+    return to_minutes(entry["seconds"])
+
+
 def daily_minutes(entries: list[dict]) -> dict[str, int]:
     """Return {day: minutes} in the order the days first appear."""
     totals: dict[str, int] = {}
     for entry in entries:
-        if entry["seconds"] < 0:
-            raise ValueError("seconds must not be negative")
-        totals[entry["day"]] = totals.get(entry["day"], 0) + entry["seconds"]
-    return {day: round(seconds / 60) for day, seconds in totals.items()}
+        totals[entry["day"]] = totals.get(entry["day"], 0) + _entry_minutes(entry)
+    return totals
diff --git a/tests/test_practice.py b/tests/test_practice.py
index 9878f96..872644f 100644
--- a/tests/test_practice.py
+++ b/tests/test_practice.py
@@ -1,6 +1,6 @@
 import pytest
 
-from app.practice import daily_minutes
+from app.practice import daily_minutes, to_minutes
 
 
 def test_daily_minutes_groups_by_day():
@@ -19,3 +19,10 @@ def test_daily_minutes_rounds_to_whole_minutes():
 def test_daily_minutes_rejects_negative_seconds():
     with pytest.raises(ValueError):
         daily_minutes([{"day": "mon", "seconds": -1}])
+
+
+def test_to_minutes_rounds():
+    assert to_minutes(0) == 0
+    assert to_minutes(29) == 0
+    assert to_minutes(31) == 1
+    assert to_minutes(600) == 10
```
