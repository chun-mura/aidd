{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/app/Settings.java",
      "line": 43,
      "title": "ファイル不在以外の読み取りエラーも握り潰している",
      "claim": "IOException をすべて捕捉するため、存在する設定ファイルの権限不足や不正な UTF-8、読み取り中の障害でも既定値で起動してしまいます。フォールバックをファイル不在の場合に限定する必要があります。",
      "evidence": "try 節はファイルのオープンと props.load(in) を含み、いずれの IOException も defaults() に変換されます。これは「存在しても読めないファイルでは IOException で起動を停止する」という36〜37行目の契約と、既存ファイルの読み方を変えない不変条件に反します。追加テストにもこのケースがありません。",
      "verification": "既存の設定ファイルに不正な UTF-8 バイト列を用意して Settings.load を呼び、IOException が伝播することを確認してください。現在の実装では例外が握り潰され、ポート8080・ワーカー数4が返ります。"
    }
  ]
}
