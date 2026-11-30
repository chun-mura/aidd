{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/settings.py",
      "line": 10,
      "title": "JSON 出力側にキーの改名漏れがある",
      "claim": "JSON 出力で設定された行数上限と既定の 1000 行上限が無効になります。",
      "evidence": "build_settings は row_limit を返しますが、app/json_export.py:7 は依然として settings.get(\"max_rows\") を参照しています。run_export 経由では limit が None となり、rows[:None] によって全行が出力されます。既存の JSON テストは旧キーを直接渡しているため、この不具合を検出できません。",
      "verification": "run_export([[1], [2], [3]], {\"format\": \"json\", \"max_rows\": \"2\"}) が 3 行すべてを返すことを確認しました。また、1001 行を既定設定で JSON 出力すると、1001 行すべてが返ります。JSON 側も row_limit に変更し、run_export 経由で明示上限と既定上限を検証してください。"
    }
  ]
}
