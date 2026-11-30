{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/json_export.py",
      "line": 7,
      "title": "JSON 出力で設定キーの改名が漏れている",
      "claim": "JSON エクスポーターが旧キー max_rows を参照しているため、指定した上限も既定の 1000 行も適用されません。",
      "evidence": "build_settings は row_limit を返しますが、export_json は settings.get(\"max_rows\") を使っています。run_export 経由では limit が None となり、rows[:None] が全行を出力します。既存の JSON テストは旧キーの辞書を直接渡すため、この不具合を検出できません。",
      "verification": "run_export([[1], [2], [3]], {\"format\": \"json\", \"max_rows\": \"2\"}) が実際には \"[[1], [2], [3]]\" を返すことを確認しました。また、上限未指定で 1001 行を渡すと全 1001 行が出力されます。参照を row_limit に変更し、run_export 経由で指定上限と既定上限を検証してください。"
    }
  ]
}
