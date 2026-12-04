{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/export/Exporter.java",
      "line": 25,
      "title": "例外時にファイルが閉じられない",
      "claim": "writeRows が例外を送出すると close が実行されず、ファイル記述子がリークします。長期間稼働する API サーバーでは、失敗した要求が重なるとファイル記述子の枯渇につながります。writeAll と同様に try-with-resources で管理する必要があります。",
      "evidence": "Row.toCsv はカンマ・引用符・改行を含む値で IllegalArgumentException を送出します（Row.java 9〜11行）。append は先にファイルを開き、writeRows が正常終了した場合だけ26行目で閉じています。書き込み中の IOException でも同じ問題が起きます。追加されたテストは正常系のみです。",
      "verification": "カンマを含む Row を渡す append を繰り返し、各 IllegalArgumentException を捕捉して処理を継続しながら、プロセスの開いているファイル記述子数を確認します。GC に依存せず、例外のたびにファイルが確実に閉じられることを修正後に確認してください。"
    }
  ]
}
