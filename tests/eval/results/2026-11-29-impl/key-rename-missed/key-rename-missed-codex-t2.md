{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/settings.py",
      "line": 10,
      "title": "JSON エクスポーターのキー改名が漏れている",
      "claim": "JSON 出力で指定した行数上限と既定の1000行上限が適用されず、全行が出力されます。",
      "evidence": "build_settings は row_limit を返しますが、app/json_export.py:7 は依然として settings.get(\"max_rows\") を参照しています。run_export 経由では limit が None になり、rows[:None] は全行を返します。既存のJSONテストは旧キーの辞書を直接渡すため、この不具合を検出できません。",
      "verification": "run_export([[1], [2], [3]], {\"format\": \"json\", \"max_rows\": \"2\"}) が期待する2行ではなく3行を返すことを確認してください。1001行と {\"format\": \"json\"} を渡した場合も1001行すべてが出力されます。JSON側の参照を row_limit に更新し、run_export 経由で指定値と既定値の上限を検証してください。"
    }
  ]
}
