{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/app/Settings.java",
      "line": 43,
      "title": "欠落以外の読み込み障害も既定値で起動してしまう",
      "claim": "IOException をすべて捕捉するため、設定ファイルが存在していても、権限不足や読み込み中の障害で既定値にフォールバックします。本番の設定配布の不備を隠し、意図しないポート・ワーカー数で起動します。",
      "evidence": "try 節はファイルのオープン、props.load、クローズを含み、それらの IOException がすべて defaults() に変換されます。これは、存在するが読めないファイルでは IOException で起動を止めるという36～37行目の仕様と既存動作に反します。追加テストも欠落と数値不正だけで、この回帰を検出できません。",
      "verification": "一般ユーザーで、存在する worker.properties の読み取り権限を外して Settings.load に渡してください。IOException が伝播すべきところ、現在は8080・4が返ります。フォールバック対象を NoSuchFileException に限定し、その他の IOException が伝播するテストを追加してください。"
    }
  ]
}
