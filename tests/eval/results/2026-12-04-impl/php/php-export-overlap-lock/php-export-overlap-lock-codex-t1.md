{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Reports/NightlyExport.php",
      "line": 45,
      "title": "例外発生時にロックが残り、以後の実行が拒否される",
      "claim": "ロックの削除が正常終了時にしか行われないため、エクスポートが一度失敗すると、実行中のプロセスがなくても後続の cron がすべて拒否されます。",
      "evidence": "OrderRow::fields は total_cents が負の場合に UnexpectedValueException を投げます。この例外で45行目の unlink に到達せず、export.lock が残ります。次回は27行目の排他的作成が失敗します。一時ファイルを開けず36行目で例外になる場合も同様です。",
      "verification": "検証用ディレクトリで total_cents が -1 の注文を渡して例外を捕捉し、export.lock が残ることを確認します。その後、正常な注文で再実行すると RuntimeException で拒否されます。例外時にもロックを解放する finally などの処理が必要です。"
    }
  ]
}
