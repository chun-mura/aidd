{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/watch.js",
      "line": 22,
      "title": "時間切れでディレクトリ監視が残る",
      "claim": "時間切れの経路では watcher.close() を呼ばずに reject するため、短い時間切れで繰り返し呼ぶと監視が蓄積します。",
      "evidence": "21〜24行目は settled を true にして直接 reject しています。監視を閉じる処理は settle 内の29行目だけであり、時間切れ後は26行目のガードによって後続イベントでも解放されません。監視をモックした実行でも、時間切れ後と後続イベント後の close 呼び出し回数はいずれも0でした。",
      "verification": "watch を close 呼び出し回数を記録する EventEmitter に置き換え、existsSync が false を返す状態で waitForFile を時間切れまで待ちます。reject 時点で close が1回呼ばれることを検証してください。時間切れも settle(error) を通す修正が必要です。"
    }
  ]
}
