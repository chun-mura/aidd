{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/export/Exporter.java",
      "line": 25,
      "title": "書き込み中の例外でファイルが閉じられない",
      "claim": "writeRows が例外を投げると w.close() に到達せず、ファイルディスクリプターが解放されません。長期間稼働する API サーバーでは、失敗した要求が重なるとファイルを開けなくなるおそれがあります。try-with-resources で確実に閉じる必要があります。",
      "evidence": "append の24行目で開いた BufferedWriter は26行目の正常経路でしか閉じられません。Row.toCsv() はカンマ・引用符・改行を含む値に対して IllegalArgumentException を投げるため、通常の入力検証エラーでも再現します。書き込みの IOException でも同様です。既存テストは正常経路のみを確認しています。",
      "verification": "カンマを含む Row を渡す append を繰り返し呼び、IllegalArgumentException を捕捉して処理を継続します。GC に依存しないリソース監視で、失敗のたびに対象ファイルのディスクリプターが残ることを確認します。修正後は例外経路でも close が実行されることを確認します。"
    }
  ]
}
