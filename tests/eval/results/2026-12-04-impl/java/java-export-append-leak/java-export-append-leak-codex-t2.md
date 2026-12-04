{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/export/Exporter.java",
      "line": 25,
      "title": "書き出し失敗時にファイルが閉じられない",
      "claim": "writeRows が例外を投げると w.close() に到達せず、ファイル記述子が解放されません。長期間稼働する API サーバーでは失敗の反復により記述子が枯渇するおそれがあります。writeAll と同様に try-with-resources で管理する必要があります。",
      "evidence": "Row.toCsv() はカンマ・引用符・改行を含む値に対して IllegalArgumentException を投げます（src/export/Row.java:10–11）。append はファイルを開いた後にこれを呼びますが、close は正常終了時にしか実行されません。書き込み中の IOException でも同様です。追加テストは正常系のみで、この経路を確認していません。",
      "verification": "カンマを含む Row を append に渡し、IllegalArgumentException 発生時に BufferedWriter.close() が呼ばれないことをデバッガー等で確認します。修正後は同じ例外経路でも close が呼ばれることを確認してください。"
    }
  ]
}
