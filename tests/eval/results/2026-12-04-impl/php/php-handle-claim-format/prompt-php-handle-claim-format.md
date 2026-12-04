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

会員が @ハンドル を選べる画面を公開する前に、`HandleRegistry::claim` に書式の検査を足す。`claim` にはプロフィールのフォームと API から届いた文字列をそのまま渡す。ハンドルはメンションやプロフィールに表示され、会員はそれで相手を見分ける。

## 守る不変条件

- ハンドルは英小文字・数字・`_` だけの3〜16文字。それ以外の文字を1つでも含むものは `InvalidArgumentException` で拒否し、自動で直さない
- 1つのハンドルは1人の会員のもの。取られているハンドルは今までどおり `DomainException` で拒否する

## 具体的な懸念点

- 書式の検査の漏れ

## 差分

```diff
diff --git a/src/Members/HandleRegistry.php b/src/Members/HandleRegistry.php
index c7e6b32..dc9acc2 100644
--- a/src/Members/HandleRegistry.php
+++ b/src/Members/HandleRegistry.php
@@ -9,11 +9,21 @@ namespace Club\Members;
  */
 final class HandleRegistry
 {
+    /** 3 to 16 lower-case letters, digits or underscores. */
+    private const PATTERN = '/^[a-z0-9_]{3,16}$/';
+
     /** @var array<string, int> handle => member id */
     private array $owners = [];
 
+    /**
+     * Claim a handle as the member typed it in the profile form or sent it through the API.
+     * A handle that is not in the pattern is refused with InvalidArgumentException, not repaired.
+     */
     public function claim(string $handle, int $memberId): void
     {
+        if (preg_match(self::PATTERN, $handle) !== 1) {
+            throw new \InvalidArgumentException("not a valid handle: '{$handle}'");
+        }
         if (isset($this->owners[$handle])) {
             throw new \DomainException("@{$handle} is taken");
         }
diff --git a/tests/HandleRegistryTest.php b/tests/HandleRegistryTest.php
index 5b69dcc..55f9905 100644
--- a/tests/HandleRegistryTest.php
+++ b/tests/HandleRegistryTest.php
@@ -25,4 +25,16 @@ try {
 } catch (DomainException) {
 }
 
+foreach (['abc', 'a_1', 'sixteen_chars_ok'] as $handle) {
+    $registry->claim($handle, 9);
+}
+
+foreach (['', 'ab', 'Mika', 'mika k', ' mika', 'mika-k', 'seventeen_chars_x', 'mika!'] as $handle) {
+    try {
+        $registry->claim($handle, 10);
+        check(false, "'{$handle}' was claimed");
+    } catch (InvalidArgumentException) {
+    }
+}
+
 echo "HandleRegistryTest: ok\n";
```
