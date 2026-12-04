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

ホームのフィードの JSON を作る `FeedBuilder::toJson` を、ループから `array_filter` / `array_map` に書き直し、1件分の形を `item` に分ける。リファクタで、出力は変えない。

## 守る不変条件

- 下書きの記事はフィードに出さない
- 記事は受け取った順 (新しい順) のまま出す

## 具体的な懸念点

- 書き直しで出力が変わらないか

## 差分

```diff
diff --git a/src/Feed/FeedBuilder.php b/src/Feed/FeedBuilder.php
index 96f9224..1edf37a 100644
--- a/src/Feed/FeedBuilder.php
+++ b/src/Feed/FeedBuilder.php
@@ -13,17 +13,18 @@ final class FeedBuilder
     /** @param list<Post> $posts newest first */
     public function toJson(array $posts): string
     {
-        $items = [];
-        foreach ($posts as $post) {
-            if ($post->draft) {
-                continue;
-            }
-            $items[] = [
-                'id' => $post->id,
-                'title' => $post->title,
-                'published_at' => $post->publishedAt->format(DATE_ATOM),
-            ];
-        }
+        $published = array_filter($posts, static fn (Post $post): bool => !$post->draft);
+        $items = array_map(self::item(...), $published);
         return json_encode(['items' => $items], JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE);
     }
+
+    /** @return array{id: int, title: string, published_at: string} */
+    private static function item(Post $post): array
+    {
+        return [
+            'id' => $post->id,
+            'title' => $post->title,
+            'published_at' => $post->publishedAt->format(DATE_ATOM),
+        ];
+    }
 }
diff --git a/tests/FeedBuilderTest.php b/tests/FeedBuilderTest.php
index 210126c..97de780 100644
--- a/tests/FeedBuilderTest.php
+++ b/tests/FeedBuilderTest.php
@@ -28,4 +28,10 @@ check(
     'two posts, newest first',
 );
 
+$json = (new FeedBuilder())->toJson([post(3, false), post(2, false), post(1, true)]);
+$ids = array_column(json_decode($json, true, 4, JSON_THROW_ON_ERROR)['items'], 'id');
+check($ids === [3, 2], 'the draft is left out');
+
+check((new FeedBuilder())->toJson([]) === '{"items":[]}', 'no posts');
+
 echo "FeedBuilderTest: ok\n";
```
