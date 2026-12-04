{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "rates/client.go",
      "line": 63,
      "title": "タイムアウトのたびに goroutine が永久に残る",
      "claim": "タイムアウト後に SDK が戻っても、結果送信用の goroutine が終了しません。長期間稼働するサーバーでは、タイムアウトのたびに goroutine とメモリが蓄積します。",
      "evidence": "done は60行目で作られるバッファなしチャネルです。タイムアウト分岐で Rate が戻ると受信者がいなくなるため、SDK 呼び出しが完了しても63行目の送信で永久にブロックします。既存テストは release を閉じますが、その後の goroutine の終了を検証していません。",
      "verification": "SDK を任意に解放できる Source でタイムアウトを繰り返し、すべての SDK 呼び出しを解放した後に goroutine profile を確認すると、63行目のチャネル送信で停止した goroutine が呼び出し回数分残ります。done を容量1のチャネルにすれば、呼び出し元が戻った後も送信して終了できます。"
    }
  ]
}
