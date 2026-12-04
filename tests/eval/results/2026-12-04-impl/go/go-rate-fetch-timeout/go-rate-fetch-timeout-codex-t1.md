{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "rates/client.go",
      "line": 63,
      "title": "タイムアウトごとに goroutine が永久に残る",
      "claim": "タイムアウトで Rate が戻った後、SDK の呼び出しが終了しても、結果を送信する goroutine が永久にブロックします。長期間稼働するサーバーではタイムアウトのたびに goroutine とメモリが蓄積します。",
      "evidence": "done は60行目で作る非バッファチャネルです。タイムアウト分岐が戻ると受信者がいなくなるため、63行目の送信は完了しません。既存の TestRateTimeout も release を閉じるだけで、この送信の完了を確認していません。容量1のチャネルにすれば、SDK が戻った後に送信して終了できます。",
      "verification": "複数の Rate 呼び出しをタイムアウトさせ、その後 SDK を解放して goroutine のスタックを確認してください。SDK が終了した後も rates/client.go:63 のチャネル送信で呼び出し数分の goroutine が残ります。"
    }
  ]
}
