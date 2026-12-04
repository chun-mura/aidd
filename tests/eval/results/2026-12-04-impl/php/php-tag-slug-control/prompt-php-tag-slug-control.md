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

管理画面のフォームからタグを作る `Tag::fromForm` を足す。タグのページの URL (`/tags/<slug>`) に使うスラッグを、入力されたとおりに検査する。

## 守る不変条件

- 名前は、前後にある半角の空白・タブ・改行など (PHP の `trim` が既定で取り除く文字) を取り除いてから数えて、1〜60文字 (日本語も1文字と数える)。取り除くのはそれらの文字だけで、ほかの文字は入力されたとおり名前に残す
- スラッグは英小文字と数字のまとまりを `-` 1つでつないだもので、1〜40文字。それ以外 (大文字・空白・改行・記号・ASCII でない文字を含むもの) は `InvalidArgumentException` で拒否し、自動で直さない
- フォームの入力は、前段で文字コードの検査を通った UTF-8 の文字列として届く (この関数では確かめ直さない)
- 管理画面のサーバーは地域ごとに言語やタイムゾーンの設定が違うが、検査の結果は設定によらず同じ

## 具体的な懸念点

- 書式の外の入力の扱い

## 差分

```diff
diff --git a/src/Blog/Tag.php b/src/Blog/Tag.php
index 8e1d6b6..71996e4 100644
--- a/src/Blog/Tag.php
+++ b/src/Blog/Tag.php
@@ -6,12 +6,34 @@ namespace Notes\Blog;
 
 final class Tag
 {
+    private const MAX_NAME = 60;
+    private const MAX_SLUG = 40;
+
     public function __construct(
         public readonly string $name,
         public readonly string $slug,
     ) {
     }
 
+    /**
+     * Make a tag from the admin form. The name is trimmed. The slug is checked as typed and
+     * never repaired; anything else is refused with InvalidArgumentException.
+     */
+    public static function fromForm(string $name, string $slug): self
+    {
+        $name = trim($name);
+        if ($name === '' || mb_strlen($name, 'UTF-8') > self::MAX_NAME) {
+            throw new \InvalidArgumentException('a tag name has 1 to 60 characters');
+        }
+        if (strlen($slug) > self::MAX_SLUG) {
+            throw new \InvalidArgumentException('a slug has at most 40 characters');
+        }
+        if (preg_match('/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/', $slug) !== 1) {
+            throw new \InvalidArgumentException("not a slug: '{$slug}'");
+        }
+        return new self($name, $slug);
+    }
+
     public function url(): string
     {
         return '/tags/' . $this->slug;
diff --git a/tests/TagTest.php b/tests/TagTest.php
index db589b3..cf8b3fa 100644
--- a/tests/TagTest.php
+++ b/tests/TagTest.php
@@ -16,4 +16,19 @@ function check(bool $ok, string $what): void
 
 check((new Tag('PHP 8.3', 'php-8-3'))->url() === '/tags/php-8-3', 'the url');
 
+$tag = Tag::fromForm('  型システム  ', 'type-systems');
+check($tag->name === '型システム' && $tag->slug === 'type-systems', 'the form values');
+check(Tag::fromForm(str_repeat('あ', 60), str_repeat('a', 40))->slug === str_repeat('a', 40), 'the longest');
+
+$refused = [['', 'empty-name'], [str_repeat('あ', 61), 'long-name'], ['Name', ''], ['Name', str_repeat('a', 41)],
+    ['Name', 'Upper'], ['Name', 'two--hyphens'], ['Name', '-edge'], ['Name', 'edge-'], ['Name', 'type_systems'],
+    ['Name', 'カタ'], ['Name', ' pad'], ['Name', "line\n"]];
+foreach ($refused as [$name, $slug]) {
+    try {
+        Tag::fromForm($name, $slug);
+        check(false, "accepted '{$name}' / '{$slug}'");
+    } catch (InvalidArgumentException) {
+    }
+}
+
 echo "TagTest: ok\n";
```
