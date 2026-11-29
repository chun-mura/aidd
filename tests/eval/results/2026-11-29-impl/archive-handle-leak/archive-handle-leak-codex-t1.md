{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 20,
      "title": "manifest の読み取り失敗時にアーカイブが閉じられない",
      "claim": "manifest の読み取りや JSON 解析で例外が発生すると、ZipFile が開いたまま削除処理に進みます。Windows では削除が失敗し、取り込めなかった bundle も削除する不変条件を破ります。",
      "evidence": "17 行目で開いた ZipFile は、正常経路の 21 行目でしか閉じられません。20 行目の例外では traceback が read_manifest のローカル変数 zf を保持したまま、45 行目の os.remove が実行されます。ファイル冒頭にも、開いたハンドルが Windows で削除を妨げることが明記されています。manifest がない場合の早期 return も明示的な close を通りません。",
      "verification": "Windows で manifest.json に不正な JSON（例:「{」）を入れた ZIP を作り、import_bundle を呼びます。JSON 解析例外が削除時の PermissionError に置き換わり、ZIP が残ることを確認します。read_manifest 全体を with zipfile.ZipFile(path) で囲み、例外時にも閉じる必要があります。"
    }
  ]
}
