{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 17,
      "title": "アーカイブをすべての経路で閉じる必要がある",
      "claim": "manifest が無い場合の早期 return と、読み取り・JSON 解析の例外時にアーカイブが閉じられません。特に解析例外では traceback が zf を保持するため、Windows で finally の os.remove が失敗し、取り込めなかった bundle を削除する不変条件に違反します。",
      "evidence": "close() は21行目の正常経路にしかありません。モジュール冒頭でも、削除前にすべての reader がハンドルを閉じる必要があると明記されています。モックによる確認でも、manifest 無しと不正 JSON の両経路で close が呼ばれませんでした。",
      "verification": "ZipFile を close 呼び出しを記録するモックに置き換え、manifest 無しと不正 JSON のケースを実行します。両方で確実に閉じられること、および Windows で不正 manifest の import_bundle 後にもファイルが削除されることを確認してください。with 文で ZipFile を管理すれば例外経路も保護できます。"
    }
  ]
}
