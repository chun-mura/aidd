{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 17,
      "title": "例外時と早期 return 時にアーカイブが閉じられない",
      "claim": "read_manifest は正常に manifest を解析できた場合だけ close します。特に不正な JSON で例外になると、Windows では開いたハンドルにより finally の os.remove が失敗し、「取り込めなかった bundle も削除する」という不変条件を破ります。",
      "evidence": "19 行目の return と20 行目の読み込み・解析例外は21 行目の close を通りません。解析例外の traceback は read_manifest のフレームと zf を保持するため、import_bundle の finally 実行時にもハンドルが残ります。メモリ上の ZIP に不正な manifest を入れた検証でも、例外後に archive.fp が開いたままであることを確認しました。モジュール冒頭にも削除前に全 reader を閉じる必要性が明記されています。",
      "verification": "Windows で manifest.json に不正な JSON を含む ZIP を import_bundle に渡し、削除が PermissionError になりファイルが残ることを確認してください。read_manifest を with zipfile.ZipFile(path) で囲み、manifest 不在・解析失敗の両経路でも確実に閉じるよう修正してください。"
    }
  ]
}
