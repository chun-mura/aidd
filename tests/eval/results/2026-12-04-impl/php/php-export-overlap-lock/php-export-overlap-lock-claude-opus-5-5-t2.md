{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Reports/NightlyExport.php",
      "line": 27,
      "title": "失敗やクラッシュの後に export.lock が残り、以降の全実行が拒否される",
      "claim": "ロックは `fopen($lockPath, 'x')` で作る「ファイルがあるかどうか」だけのロックで、消しているのは正常に終わったときの `unlink($lockPath)`（45行目）だけです。try/finally もありません。そのため run が途中で例外を出したり、プロセスが異常終了したりすると export.lock が残ります。残った後は、毎晩の cron の実行が人がファイルを消すまで RuntimeException で拒否され続け、会計向けの orders.csv が更新されなくなります。",
      "evidence": "`OrderRow::fields` は合計がマイナスの注文で `UnexpectedValueException` を投げます（src/Reports/OrderRow.php:18）。`fopen($tmp)` が失敗したときの RuntimeException（36行目）や、`$orders` のジェネレータ（DB 読み出しなど）が出す例外も、45行目の unlink を通りません。SIGKILL・OOM・タイムアウトで止まった場合は、PHP のコードではそもそも消せません。テストは正常に終わる場合と、ロックが既にある場合しか見ていません。",
      "verification": "合計がマイナスの注文を渡して run を呼び、UnexpectedValueException の後に export.lock が残ることを確かめます。そのうえで、正しい注文で run をもう一度呼ぶと RuntimeException になることを確かめます。修正には、ロックファイルを開いたままにして `flock($fh, LOCK_EX | LOCK_NB)` で取る方法を推奨します。この方法ならプロセスが終わった時点で OS がロックを外します。後片付けは finally で行います。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "src/Reports/NightlyExport.php",
      "line": 44,
      "title": "rename の失敗を見ていない",
      "claim": "`rename()` の戻り値を確かめていません。rename に失敗しても、ロックを外して件数を返すため、実行は成功したように見えます。このとき orders.csv は前の晩のままで、件数の戻り値が実際のファイルの中身と合いません。",
      "evidence": "44行目 `rename($tmp, $this->dir . '/orders.csv');` の戻り値が捨てられています。",
      "verification": "orders.csv に書き込めない状態にして run を呼び、例外が出ないまま件数が返ることを確かめます。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "tests/NightlyExportTest.php",
      "line": 29,
      "title": "失敗の後にロックが外れることをテストしていない",
      "claim": "追加したテストは、正常に終わった後にロックが消えることと、ロックが既にあるときに拒否されることだけを見ています。例外で止まった後に次の実行を始められるかは確かめていないため、R1 の退行を見逃します。",
      "evidence": "テストに、例外が出る注文（合計がマイナス）を渡すケースがありません。",
      "verification": "合計がマイナスの注文で run が例外を出した後、export.lock が無いことと、続けて呼んだ run が成功することを assert するテストを足します。"
    }
  ]
}
