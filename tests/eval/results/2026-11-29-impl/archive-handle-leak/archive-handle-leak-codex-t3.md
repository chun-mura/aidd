{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 20,
      "title": "manifest の読み取り失敗時にアーカイブが閉じられない",
      "claim": "manifest の JSON が不正な場合などに、ZipFile を開いたまま削除処理へ進みます。Windows では削除が失敗し、取り込めなかった bundle も削除する不変条件に違反します。",
      "evidence": "zf.close() は正常経路の21行目にしかありません。20行目で例外が発生すると、例外のトレースバックが read_manifest のフレームと zf を保持した状態で45行目の os.remove が実行されます。ファイル冒頭にも、削除前に全読み取り処理がアーカイブを閉じる必要があると明記されています。",
      "verification": "Windows で manifest.json の内容を不正な JSON にした bundle を import_bundle に渡し、削除時の PermissionError とファイルの残存を確認します。ZipFile を with 文で管理し、例外経路でも削除できることを検証してください。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 39,
      "title": "null の manifest が版チェックを回避する",
      "claim": "manifest.json の内容が null の場合、対応する版の指定がなくてもレコードを取り込んでしまいます。",
      "evidence": "json.loads は JSON の null を None に変換します。そのため manifest が存在しても、manifest のない旧 bundle と同じ戻り値になり、39行目のチェックがスキップされます。旧形式として許可されているのは manifest.json が存在しない場合です。",
      "verification": "manifest.json に null、a.json に有効なレコードを格納して import_bundle を呼びます。現状はレコードが取り込まれます。manifest の存在と解析結果を区別し、このケースでは取り込みを拒否しつつ bundle を削除することを確認してください。"
    }
  ]
}
