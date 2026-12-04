{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Reports/NightlyExport.php",
      "line": 45,
      "title": "異常終了するとロックが残り、以降の実行を拒否し続ける",
      "claim": "ロックの削除が正常終了時にしか行われません。一度でも出力ファイルのオープンや注文の列挙が失敗すると、実行が終了しても export.lock が残り、翌日以降の cron も常に RuntimeException で拒否されます。",
      "evidence": "27行目でロックを作成した後、36行目の例外や39行目の iterable が投げる例外から45行目の unlink に到達する経路はありません。既存テストは正常終了時と既存ロックの拒否だけを確認しています。例外時は finally で解放する必要があり、プロセス強制終了にも対応するならプロセス終了で解放される flock 等の方式を検討すべきです。",
      "verification": "注文を1件 yield した後に RuntimeException を投げる Generator を run に渡し、例外を捕捉した後に正常な注文で再実行します。現在の実装では、最初の実行が終了しているのに残存ロックによって再実行が拒否されます。"
    }
  ]
}
