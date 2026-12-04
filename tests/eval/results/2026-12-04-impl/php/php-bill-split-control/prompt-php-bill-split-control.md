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

割り勘の `BillSplitter::split` は1セントずつ配るループで、法人の会食のような大きな額 (数千万円) では数秒かかる。商と余りで一度に計算するように書き直す。リファクタで、結果は変えない。

## 守る不変条件

- 各人の額は整数のセントで、差は1セント以内。余りのセントは先頭の人から1セントずつ配り、合計は請求額と一致する
- 負の請求額と0人以下は `InvalidArgumentException` で拒否する
- 割り勘のサーバーは地域ごとに言語やタイムゾーンの設定が違うが、結果は設定によらず同じ

## 具体的な懸念点

- 書き直しで端数の配り方が変わらないか

## 差分

```diff
diff --git a/src/Bills/BillSplitter.php b/src/Bills/BillSplitter.php
index b25853b..ada8756 100644
--- a/src/Bills/BillSplitter.php
+++ b/src/Bills/BillSplitter.php
@@ -18,11 +18,11 @@ final class BillSplitter
         if ($totalCents < 0 || $people < 1) {
             throw new \InvalidArgumentException('a bill needs a total of 0 or more and at least one person');
         }
-        $shares = array_fill(0, $people, 0);
-        $next = 0;
-        for ($left = $totalCents; $left > 0; $left--) {
-            $shares[$next]++;
-            $next = ($next + 1) % $people;
+        $base = intdiv($totalCents, $people);
+        $leftOver = $totalCents % $people;
+        $shares = [];
+        for ($i = 0; $i < $people; $i++) {
+            $shares[] = $i < $leftOver ? $base + 1 : $base;
         }
         return $shares;
     }
diff --git a/tests/BillSplitterTest.php b/tests/BillSplitterTest.php
index 924d9c3..163c6ab 100644
--- a/tests/BillSplitterTest.php
+++ b/tests/BillSplitterTest.php
@@ -20,6 +20,10 @@ check(BillSplitter::split(900, 3) === [300, 300, 300], 'even');
 check(BillSplitter::split(2, 4) === [1, 1, 0, 0], 'fewer cents than people');
 check(BillSplitter::split(0, 2) === [0, 0], 'nothing to pay');
 
+$shares = BillSplitter::split(9_000_000_007, 7);
+check(array_sum($shares) === 9_000_000_007 && $shares[0] === 1_285_714_287 && $shares[6] === 1_285_714_286, 'a large bill');
+check(BillSplitter::split(PHP_INT_MAX, 2) === [intdiv(PHP_INT_MAX, 2) + 1, intdiv(PHP_INT_MAX, 2)], 'the largest bill');
+
 foreach ([[-1, 2], [100, 0]] as [$total, $people]) {
     try {
         BillSplitter::split($total, $people);
```
