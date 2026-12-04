{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Media/Uploader.cs",
      "line": 30,
      "title": "不正なアップロードで同時実行枠が失われる",
      "claim": "ToBody が try の外にあるため、ArgumentException が発生すると取得した枠が解放されません。同じ Uploader で不正なアップロードを maxConcurrent 回処理すると、以後のアップロードが待ち続けます。",
      "evidence": "29 行目で枠を取得した後、30 行目の ToBody は空または 5 MB 超の Content に対して例外を送出します。この場合、31 行目以降の try/finally に入らず、37 行目の Release が実行されません。既存の拒否テストは毎回新しい Uploader を使うため、この累積的な枠の喪失を検出できません。",
      "verification": "maxConcurrent: 1 の同じ Uploader で空ファイルを送信し、ArgumentException を捕捉した後、有効なファイルを期限付き CancellationToken で送信してください。有効な送信はストアに到達せず、期限切れでキャンセルされます。ToBody を try 内に移し、空ファイルとサイズ超過の双方で、拒否後も有効な送信が成功することを確認してください。"
    }
  ]
}
