{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/settings.py",
      "line": 10,
      "title": "JSON 出力側にキーの改名漏れがある",
      "claim": "JSON 出力では指定した行数上限も既定の 1000 行上限も適用されなくなります。",
      "evidence": "build_settings は row_limit を返しますが、app/json_export.py:7 は settings.get(\"max_rows\") を参照しています。run_export 経由では limit が None となり、全行が出力されます。既存の JSON テストは旧キーの辞書を直接渡すため、この不具合を検出できません。",
      "verification": "run_export([[1], [2], [3]], {\"format\": \"json\", \"max_rows\": \"2\"}) が 3 行すべてを返すことを確認しました。また、1001 行を上限未指定で JSON 出力すると 1001 行すべてが返ります。JSON 側の参照を row_limit に変更し、run_export 経由で指定上限と既定上限を検証してください。"
    }
  ]
}
