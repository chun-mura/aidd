{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/exporter.hpp",
      "line": 20,
      "title": "CsvExporter の拡張子メソッドが改名されていない",
      "claim": "CsvExporter が extension() をオーバーライドしなくなり、CSV のダウンロード名が .csv から .txt に変わります。",
      "evidence": "src/csv_exporter.hpp:24 は file_extension() のままです。そのため download_name() が呼ぶ extension() は基底クラスの実装となり、\".txt\" を返します。既存テストは CSV の内容だけを確認しており、この退行を検出できません。",
      "verification": "CsvExporter csv に対して reports::download_name(csv, \"sales\") == \"sales.csv\" を確認するテストを追加すると失敗します。CsvExporter::file_extension() も extension() に改名し、override を付けて確認してください。"
    }
  ]
}
