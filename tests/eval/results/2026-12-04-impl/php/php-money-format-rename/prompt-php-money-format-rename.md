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

`Money::show` と `Money::showTotal` は名前から何を返すのか分かりにくいので、`formatCents` と `formatTotal` に改名する。名前だけの変更で、挙動は変えない。

## 守る不変条件

- レシートに印字する金額の書式 (`12.34`・`-0.05`・`TOTAL 12.99`) は変えない

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/src/Pricing/Money.php b/src/Pricing/Money.php
index b8ded6e..2010db4 100644
--- a/src/Pricing/Money.php
+++ b/src/Pricing/Money.php
@@ -7,16 +7,20 @@ namespace Shop\Pricing;
 final class Money
 {
     /** An amount in cents as printed on receipts: "12.34", "-0.05". */
-    public static function show(int $cents): string
+    public static function formatCents(int $cents): string
     {
         $sign = $cents < 0 ? '-' : '';
         $abs = abs($cents);
         return sprintf('%s%d.%02d', $sign, intdiv($abs, 100), $abs % 100);
     }
 
-    /** @param list<int> $cents */
-    public static function showTotal(array $cents): string
+    /**
+     * The total line printed under the items.
+     *
+     * @param list<int> $cents
+     */
+    public static function formatTotal(array $cents): string
     {
-        return 'TOTAL ' . self::show(array_sum($cents));
+        return 'TOTAL ' . self::formatCents(array_sum($cents));
     }
 }
diff --git a/tests/MoneyTest.php b/tests/MoneyTest.php
index 0a3f4af..ece376e 100644
--- a/tests/MoneyTest.php
+++ b/tests/MoneyTest.php
@@ -14,10 +14,12 @@ function check(bool $ok, string $what): void
     }
 }
 
-check(Money::show(1234) === '12.34', 'dollars and cents');
-check(Money::show(5) === '0.05', 'cents only');
-check(Money::show(-5) === '-0.05', 'a refund');
-check(Money::show(0) === '0.00', 'nothing');
-check(Money::showTotal([1250, 99, -50]) === 'TOTAL 12.99', 'the total line');
+check(Money::formatCents(1234) === '12.34', 'dollars and cents');
+check(Money::formatCents(5) === '0.05', 'cents only');
+check(Money::formatCents(-5) === '-0.05', 'a refund');
+check(Money::formatCents(0) === '0.00', 'nothing');
+check(Money::formatCents(-123456) === '-1234.56', 'a large refund');
+check(Money::formatTotal([1250, 99, -50]) === 'TOTAL 12.99', 'the total line');
+check(Money::formatTotal([]) === 'TOTAL 0.00', 'an empty receipt');
 
 echo "MoneyTest: ok\n";
```
