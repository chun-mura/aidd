{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Media/Uploader.cs",
      "line": 30,
      "title": "不正なアップロードで同時実行枠が永久に失われる",
      "claim": "ToBody が例外を投げると Release が実行されず、同時実行枠が減り続けます。同じ Uploader で不正なアップロードを maxConcurrent 回処理すると、その後のアップロードはすべて待機し続けます。ToBody の呼び出しを try 内に移す必要があります。",
      "evidence": "29行目で枠を取得した後、30行目の ToBody は try の外で実行されます。Upload.cs の17〜19行目では空または5 MB超の本文に ArgumentException を投げるため、この経路では37行目の Release に到達しません。既存の拒否テストは Uploader を使い捨てるため、この枠の漏れを検出できません。",
      "verification": "maxConcurrent: 1 の Uploader で空のアップロードを実行し、ArgumentException を捕捉した後、同じインスタンスで正常なアップロードを実行してください。修正前はストアに到達せず、キャンセルするまで待機します。5 MB超の場合も同様です。"
    }
  ]
}
