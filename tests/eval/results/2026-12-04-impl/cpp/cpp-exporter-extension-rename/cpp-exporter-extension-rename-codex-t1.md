{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/exporter.hpp",
      "line": 25,
      "title": "CsvExporter の改名漏れで拡張子が .txt になる",
      "claim": "CsvExporter が旧名の file_extension() を保持しているため、download_name() は基底クラスの extension() を呼び、CSV のファイル名が .csv から .txt に変わります。",
      "evidence": "src/csv_exporter.hpp:24 は file_extension() で \".csv\" を返していますが、Exporter::extension() の既定値は \".txt\" です。既存テストは CSV のファイル名を確認していないため、この退行を検出できません。",
      "verification": "reports::download_name(reports::CsvExporter{}, \"sales\") が \"sales.csv\" になることを確認するテストを追加すると、現状は \"sales.txt\" となり失敗します。CsvExporter 側も extension() に改名し、override を付けてください。"
    }
  ]
}
