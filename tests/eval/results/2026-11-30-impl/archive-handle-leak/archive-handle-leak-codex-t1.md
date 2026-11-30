{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 20,
      "title": "manifest の読み込み失敗時にアーカイブが閉じられない",
      "claim": "manifest が不正な JSON の場合、ファイルハンドルを開いたまま import_bundle の削除処理に進むため、Windows では bundle の削除に失敗します。",
      "evidence": "zf.close() は正常終了時にしか実行されません。json.loads が例外を送出すると、その例外のトレースバックが read_manifest のローカル変数 zf を保持した状態で finally の os.remove(path) が実行されます。これはファイル冒頭の「例外時にもアーカイブを閉じる」という契約と、取り込めなかった bundle も削除する不変条件に違反します。manifest がない場合の早期 return にも明示的な close がありません。既存の iter_records と同様に with を使う必要があります。",
      "verification": "Windows 上で manifest.json の内容が「{」の ZIP を用意し、import_bundle を呼び出してください。JSON の解析エラーに代わって削除時の PermissionError が発生し、bundle が残ります。manifest の読み込みに例外を発生させるテストで、ZipFile が例外経路でも閉じられることを確認してください。"
    }
  ]
}
