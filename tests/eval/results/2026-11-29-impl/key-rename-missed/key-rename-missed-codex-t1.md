{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/json_export.py",
      "line": 7,
      "title": "JSON 出力の設定キーに改名漏れ",
      "claim": "JSON 出力が旧キー max_rows を参照しているため、指定した上限も既定の1000行上限も適用されなくなります。",
      "evidence": "build_settings は row_limit を返しますが、export_json は settings.get(\"max_rows\") を読みます。その結果 limit が None となり、rows[:None] が全行を出力します。既存テストは旧キーの辞書を直接渡しているため、この不具合を検出できません。",
      "verification": "run_export([[1], [2], [3]], {\"format\": \"json\", \"max_rows\": \"2\"}) が3行すべてを返すことを確認しました。また、上限未指定で1001行を渡すと1001行すべてが出力されます。"
    }
  ]
}
