{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/settings.py",
      "line": 10,
      "title": "JSON 出力側のキー改名が漏れている",
      "claim": "export_json が旧キー max_rows を参照しているため、JSON 出力では指定した上限も既定の1000行制限も適用されなくなります。",
      "evidence": "build_settings は row_limit を返しますが、app/json_export.py:7 は settings.get(\"max_rows\") を取得します。結果が None となり、rows[:None] は全行を出力します。既存のJSONテストは旧キーの辞書を直接渡しているため、この不具合を検出できません。",
      "verification": "run_export([[1], [2], [3]], {\"format\": \"json\", \"max_rows\": \"2\"}) が期待する '[[1], [2]]' ではなく '[[1], [2], [3]]' を返すことを確認してください。JSON側の参照と直接呼び出しテストを row_limit に更新し、run_export 経由でも上限を検証してください。"
    }
  ]
}
