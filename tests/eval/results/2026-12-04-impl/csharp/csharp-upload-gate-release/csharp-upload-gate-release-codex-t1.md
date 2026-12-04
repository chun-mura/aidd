{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Media/Uploader.cs",
      "line": 30,
      "title": "不正なアップロードで同時実行枠が永久に失われる",
      "claim": "ToBody() が例外を投げると Release() が実行されず、不正なアップロードのたびに利用可能な枠が減ります。累計 maxConcurrent 件で、その後のアップロードはキャンセルされるまで待ち続けます。",
      "evidence": "WaitAsync() で枠を取得した後、try の外で ToBody() を呼んでいます。Upload.cs の17〜19行では、空または5 MB超の本文に対して ArgumentException を投げます。既存の拒否テストは毎回新しい Uploader を使うため、枠の喪失を検出できません。",
      "verification": "maxConcurrent: 1 の同じ Uploader に空のアップロードを送り、ArgumentException を確認した後、有効なアップロードを送ります。現状ではストアに到達せず待ち続けます。ToBody() を try 内へ移し、不正な入力の後も有効なアップロードが完了することを確認してください。"
    }
  ]
}
