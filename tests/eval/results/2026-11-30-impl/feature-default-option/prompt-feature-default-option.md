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

記事を SNS で共有するための短い path (`share_path`) を `app/slugs.py` に足す。そのために `slugify` に、slug の長さの上限 `max_length` を足す。

## 守る不変条件

- `max_length` を渡さない既存の呼び出し元 (`article_path` など) が返す slug と path は変えない。記事の path はリンクやサイトマップに保存済みで、記事はその path で引かれる
- 共有用の path は記事の ID で記事を引く。共有用の path の slug は読みやすさのためだけにある

## 具体的な懸念点

- 長いタイトルの切り方

## 差分

```diff
diff --git a/app/slugs.py b/app/slugs.py
index 13ddf1f..6c330da 100644
--- a/app/slugs.py
+++ b/app/slugs.py
@@ -5,12 +5,29 @@ import re
 _NON_WORD = re.compile(r"[^a-z0-9]+")
 
 
-def slugify(title: str) -> str:
-    """URL slug for a title: its lowercase words joined by '-'."""
+def slugify(title: str, max_length: int = 40) -> str:
+    """URL slug for a title: its lowercase words joined by '-'.
+
+    The slug keeps whole words while it fits in ``max_length`` characters.
+    A first word longer than that is cut to ``max_length``.
+    """
     words = [w for w in _NON_WORD.split(title.lower()) if w]
-    return "-".join(words)
+    slug = ""
+    for word in words:
+        candidate = f"{slug}-{word}" if slug else word
+        if len(candidate) > max_length:
+            break
+        slug = candidate
+    if not slug and words:
+        slug = words[0][:max_length]
+    return slug
 
 
 def article_path(article_id: int, title: str) -> str:
     """Path of an article page, as stored in links and sitemaps."""
     return f"/articles/{article_id}/{slugify(title)}"
+
+
+def share_path(article_id: int, title: str) -> str:
+    """Short path for sharing an article on social media."""
+    return f"/s/{article_id}/{slugify(title, max_length=20)}"
diff --git a/tests/test_slugs.py b/tests/test_slugs.py
index e45faf2..52e3832 100644
--- a/tests/test_slugs.py
+++ b/tests/test_slugs.py
@@ -1,4 +1,4 @@
-from app.slugs import article_path, slugify
+from app.slugs import article_path, share_path, slugify
 
 
 def test_slugify_joins_lowercase_words():
@@ -12,3 +12,13 @@ def test_slugify_of_no_words_is_empty():
 
 def test_article_path_uses_the_slug():
     assert article_path(7, "Hello, World!") == "/articles/7/hello-world"
+
+
+def test_slugify_keeps_whole_words_within_max_length():
+    assert slugify("How we moved our build to a new runner", max_length=20) == "how-we-moved-our"
+    assert slugify("Supercalifragilistic expialidocious", max_length=10) == "supercalif"
+
+
+def test_share_path_uses_a_short_slug():
+    title = "How we moved our build to a new runner"
+    assert share_path(7, title) == "/s/7/how-we-moved-our"
```
