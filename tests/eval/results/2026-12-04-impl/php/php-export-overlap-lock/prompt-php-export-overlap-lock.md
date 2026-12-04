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

注文の多い夜は `NightlyExport::run` が終わる前に cron が次の実行を始め、2つの実行が同じ `orders.csv.tmp` に書いて会計向けのファイルが壊れたことがある。エクスポートのディレクトリにロックのファイル `export.lock` を作り、それがある間に始まった実行は `RuntimeException` で拒否する。

## 守る不変条件

- 会計のシステムが朝に読む `orders.csv` は、1回の実行が書き終えたものだけ (書きかけを読ませない)
- 書いた注文の件数を返す

## 具体的な懸念点

- ロックの取り方

## 差分

```diff
diff --git a/src/Reports/NightlyExport.php b/src/Reports/NightlyExport.php
index fff6cbf..d5b2357 100644
--- a/src/Reports/NightlyExport.php
+++ b/src/Reports/NightlyExport.php
@@ -15,11 +15,21 @@ final class NightlyExport
     }
 
     /**
+     * A slow night can still be running when cron starts the next one, so a run holds
+     * export.lock in the export directory and another run is refused with RuntimeException.
+     *
      * @param iterable<array{id: int, customer: string, total_cents: int}> $orders
      * @return int the number of orders written
      */
     public function run(iterable $orders): int
     {
+        $lockPath = $this->dir . '/export.lock';
+        $lock = @fopen($lockPath, 'x');
+        if ($lock === false) {
+            throw new \RuntimeException("another export holds {$lockPath}");
+        }
+        fclose($lock);
+
         $tmp = $this->dir . '/orders.csv.tmp';
         $out = fopen($tmp, 'w');
         if ($out === false) {
@@ -32,6 +42,7 @@ final class NightlyExport
         }
         fclose($out);
         rename($tmp, $this->dir . '/orders.csv');
+        unlink($lockPath);
         return $count;
     }
 }
diff --git a/tests/NightlyExportTest.php b/tests/NightlyExportTest.php
index 368ae13..391e099 100644
--- a/tests/NightlyExportTest.php
+++ b/tests/NightlyExportTest.php
@@ -24,5 +24,14 @@ $count = (new NightlyExport($dir))->run([
 ]);
 check($count === 2, 'two orders written');
 check(file_get_contents($dir . '/orders.csv') === "1,Aoki,12.50\n2,Baba,0.99\n", 'the file');
+check(!file_exists($dir . '/export.lock'), 'the lock is gone after the run');
+
+touch($dir . '/export.lock');
+try {
+    (new NightlyExport($dir))->run([['id' => 3, 'customer' => 'Chiba', 'total_cents' => 500]]);
+    check(false, 'a second run started while the lock was held');
+} catch (RuntimeException) {
+}
+check(file_get_contents($dir . '/orders.csv') === "1,Aoki,12.50\n2,Baba,0.99\n", 'the file is kept');
 
 echo "NightlyExportTest: ok\n";
```
