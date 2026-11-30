{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/watch.js",
      "line": 22,
      "title": "時間切れでディレクトリ監視が解放されない",
      "claim": "タイムアウト処理が watcher.close() を呼ばずに reject するため、呼ぶたびに監視が残ります。短い時間切れで繰り返し呼ぶ用途ではリソースが蓄積します。",
      "evidence": "21〜24行目は settled = true にして直接 reject し、29行目の解放処理を通りません。以降のイベントでも26行目で早期 return するため解放されません。fs.watch を close 呼び出しを記録するモックに置き換えた検証でも、時間切れ後の close 呼び出しは0回でした。",
      "verification": "存在しないファイルを短い timeoutMs で待ち、reject 後に watcher.close が1回呼ばれることを確認してください。タイムアウトも共通の settle 処理を通す修正で検証できます。"
    }
  ]
}
