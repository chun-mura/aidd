{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/watch.js",
      "line": 22,
      "title": "時間切れ時にディレクトリ監視が残る",
      "claim": "時間切れの経路では watcher.close() が呼ばれず、呼び出すたびに監視が残ります。さらに settled を true にするため、後続のイベントでも settle による解放ができません。",
      "evidence": "21〜24行目は settled の更新と reject のみを行い、29行目の watcher.close() を通りません。watch をモックした実行でも、時間切れ後の close 呼び出し回数は0でした。短い時間切れで繰り返し呼ぶ用途では監視が蓄積し、全経路で監視を止める不変条件に違反します。",
      "verification": "close の呼び出し回数を記録する watcher を返すよう watch をモックし、存在しないファイルに対して waitForFile を時間切れにします。reject 後に close が1回呼ばれることを検証すると、現状は0回で失敗します。時間切れ処理も共通の settle を通すよう修正してください。"
    }
  ]
}
