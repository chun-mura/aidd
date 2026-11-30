{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 20,
      "title": "manifest 読み取りの例外時に ZIP が閉じられない",
      "claim": "manifest の JSON が不正な場合などに ZIP ハンドルが開いたままになり、Windows では finally の削除が失敗します。取り込めなかった bundle も削除する不変条件を満たしません。",
      "evidence": "17 行目で開いた ZIP は、20 行目の読み取りと JSON 解析が成功した場合だけ 21 行目で閉じられます。解析例外の traceback は read_manifest のフレームと zf を保持するため、45 行目の os.remove 実行時にもハンドルが残ります。また、manifest がない場合の 19 行目も明示的に閉じずに戻っています。既存の iter_records と同様に with 文によるクローズが必要です。",
      "verification": "Windows で manifest.json に不正な JSON を入れた ZIP を import_bundle に渡し、JSON 解析エラーに代わって削除時の PermissionError が発生し、ZIP が残ることを確認してください。ZipFile を追跡するテストでも、解析例外時と manifest 不在時に close が呼ばれないことを確認できます。"
    }
  ]
}
