{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/exporter.hpp",
      "line": 25,
      "title": "CsvExporter の拡張子メソッドが改名されていない",
      "claim": "CSV のダウンロード名が従来の「sales.csv」から「sales.txt」に変わります。",
      "evidence": "src/csv_exporter.hpp:24 は file_extension() のままで、新しい extension() をオーバーライドしません。この呼び出しでは基底クラスの extension() が返す「.txt」が使われます。既存テストには CSV のダウンロード名の検証がありません。",
      "verification": "reports::download_name(reports::CsvExporter{}, \"sales\") が \"sales.csv\" と一致することを検証すると失敗します。CsvExporter の file_extension() も extension() に改名し、override を付けてください。"
    }
  ]
}
