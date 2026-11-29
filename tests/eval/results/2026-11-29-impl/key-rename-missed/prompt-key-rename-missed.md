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

`build_settings` が返す設定の辞書で、行数の上限のキー `max_rows` を `row_limit` に改名する。値が「出力する行の上限」であることを名前で分かるようにするため。

## 守る不変条件

- 設定ファイルの書式は変えない (利用者が書くキーは `max_rows` のまま)
- 既定の上限は 1000 行のまま

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/app/csv_export.py b/app/csv_export.py
index f1a17a8..7847c7f 100644
--- a/app/csv_export.py
+++ b/app/csv_export.py
@@ -2,5 +2,5 @@
 
 
 def export_csv(rows: list, settings: dict) -> str:
-    limited = rows[: settings["max_rows"]]
+    limited = rows[: settings["row_limit"]]
     return "\n".join(",".join(str(value) for value in row) for row in limited)
diff --git a/app/settings.py b/app/settings.py
index 8da23ac..f8a1b50 100644
--- a/app/settings.py
+++ b/app/settings.py
@@ -1,11 +1,11 @@
 """Build the export settings from the parsed config file."""
 
-DEFAULT_MAX_ROWS = 1000
+DEFAULT_ROW_LIMIT = 1000
 
 
 def build_settings(raw: dict) -> dict:
     """Return the settings every exporter reads; each key is always present."""
     return {
         "format": raw.get("format", "csv"),
-        "max_rows": int(raw.get("max_rows", DEFAULT_MAX_ROWS)),
+        "row_limit": int(raw.get("max_rows", DEFAULT_ROW_LIMIT)),
     }
diff --git a/tests/test_exports.py b/tests/test_exports.py
index cf0a1d2..83c031d 100644
--- a/tests/test_exports.py
+++ b/tests/test_exports.py
@@ -1,3 +1,4 @@
+from app.csv_export import export_csv
 from app.export import run_export
 from app.json_export import export_json
 from app.settings import build_settings
@@ -5,7 +6,11 @@ from app.settings import build_settings
 
 def test_build_settings_defaults():
     settings = build_settings({})
-    assert settings == {"format": "csv", "max_rows": 1000}
+    assert settings == {"format": "csv", "row_limit": 1000}
+
+
+def test_build_settings_reads_max_rows_from_the_file():
+    assert build_settings({"max_rows": "5"})["row_limit"] == 5
 
 
 def test_run_export_csv_caps_rows():
@@ -13,6 +18,10 @@ def test_run_export_csv_caps_rows():
     assert run_export(rows, {"max_rows": "2"}) == "1,a\n2,b"
 
 
+def test_export_csv_caps_rows():
+    assert export_csv([[1], [2], [3]], {"row_limit": 1}) == "1"
+
+
 def test_export_json_caps_rows():
     rows = [[1], [2], [3]]
     assert export_json(rows, {"max_rows": 2}) == "[[1], [2]]"
```
