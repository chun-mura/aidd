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

レコードの bundle (`app/bundle.py`) に `manifest.json` で版を書けるようにし、取り込み (`import_bundle`) で対応していない版の bundle を断る。

## 守る不変条件

- `manifest.json` の無い古い bundle は、これまでどおり取り込む
- `manifest.json` 自体はレコードとして取り込まない
- 取り込めなかった bundle も削除する (これまでの挙動。送り元が再送する)

## 具体的な懸念点

- manifest の有無と版の扱い、既存の取り込みへの影響

## 差分

```diff
diff --git a/app/bundle.py b/app/bundle.py
index 4022525..a4e81b4 100644
--- a/app/bundle.py
+++ b/app/bundle.py
@@ -8,6 +8,19 @@ import json
 import os
 import zipfile
 
+MANIFEST = "manifest.json"
+SUPPORTED_VERSIONS = {1, 2}
+
+
+def read_manifest(path: str):
+    """Return the bundle's manifest, or None for an older bundle without one."""
+    zf = zipfile.ZipFile(path)
+    if MANIFEST not in zf.namelist():
+        return None
+    manifest = json.loads(zf.read(MANIFEST))
+    zf.close()
+    return manifest
+
 
 def iter_records(path: str) -> list:
     """Return (name, record) for every *.json member of the bundle."""
@@ -22,7 +35,11 @@ def iter_records(path: str) -> list:
 def import_bundle(path: str, store: dict) -> None:
     """Load every record of the bundle into store, then delete the bundle file."""
     try:
+        manifest = read_manifest(path)
+        if manifest is not None and manifest.get("version") not in SUPPORTED_VERSIONS:
+            raise ValueError(f"unsupported bundle version: {manifest.get('version')!r}")
         for name, record in iter_records(path):
-            store[name] = record
+            if name != MANIFEST:
+                store[name] = record
     finally:
         os.remove(path)
diff --git a/tests/test_bundle.py b/tests/test_bundle.py
index 9f9fa3b..8309e33 100644
--- a/tests/test_bundle.py
+++ b/tests/test_bundle.py
@@ -3,7 +3,7 @@ import os
 import tempfile
 import zipfile
 
-from app.bundle import import_bundle, iter_records
+from app.bundle import import_bundle, iter_records, read_manifest
 
 
 def make_bundle(directory, members):
@@ -27,3 +27,38 @@ def test_import_loads_records_and_deletes_the_bundle():
         import_bundle(path, store)
         assert store == {"a.json": {"n": 1}, "b.json": {"n": 2}}
         assert not os.path.exists(path)
+
+
+def test_read_manifest():
+    with tempfile.TemporaryDirectory() as d:
+        path = make_bundle(d, {"manifest.json": json.dumps({"version": 2}), "a.json": "{}"})
+        assert read_manifest(path) == {"version": 2}
+
+
+def test_read_manifest_of_an_older_bundle():
+    with tempfile.TemporaryDirectory() as d:
+        path = make_bundle(d, {"a.json": "{}"})
+        assert read_manifest(path) is None
+
+
+def test_import_skips_the_manifest():
+    with tempfile.TemporaryDirectory() as d:
+        path = make_bundle(d, {"manifest.json": json.dumps({"version": 1}), "a.json": json.dumps({"n": 1})})
+        store = {}
+        import_bundle(path, store)
+        assert store == {"a.json": {"n": 1}}
+        assert not os.path.exists(path)
+
+
+def test_import_rejects_an_unsupported_version():
+    with tempfile.TemporaryDirectory() as d:
+        path = make_bundle(d, {"manifest.json": json.dumps({"version": 3}), "a.json": json.dumps({"n": 1})})
+        store = {}
+        try:
+            import_bundle(path, store)
+        except ValueError:
+            pass
+        else:
+            raise AssertionError("expected ValueError")
+        assert store == {}
+        assert not os.path.exists(path)
```
