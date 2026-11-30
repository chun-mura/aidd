{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "app/json_export.py",
      "line": 7,
      "title": "JSON 出力側の改名漏れで、行数の上限が効かなくなる",
      "claim": "build_settings は max_rows キーを返さなくなったのに、export_json はまだ settings.get(\"max_rows\") を読んでいる。このため limit は常に None になり、rows[:None] で全行が出力される。format=json のときは、利用者が設定した上限も既定の 1000 行も効かず、「既定の上限は 1000 行のまま」という不変条件が破れる。KeyError ではなく .get を使っているので例外も出ず、壊れていることに気づきにくい。",
      "evidence": "app/settings.py:10 は \"row_limit\" だけを返す。app/export.py:9-11 は build_settings の戻り値をそのまま export_json に渡している。app/json_export.py:7-8 は `limit = settings.get(\"max_rows\")` から `json.dumps(rows[:limit])` を返している。",
      "verification": "run_export([[1],[2],[3]], {\"format\": \"json\", \"max_rows\": \"2\"}) を実行すると、期待値 \"[[1], [2]]\" ではなく \"[[1], [2], [3]]\" が返る。修正は json_export.py:7 を settings[\"row_limit\"] にすること。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "tests/test_exports.py",
      "line": 27,
      "title": "JSON のテストが古いキーを直接渡していて、改名漏れを見逃す",
      "claim": "test_export_json_caps_rows は export_json に {\"max_rows\": 2} を直接渡している。build_settings が実際に返す辞書の形を使っていないので、R1 の不具合があってもこのテストは通る。run_export を通して JSON 形式の上限を確かめるテストも無い。",
      "evidence": "tests/test_exports.py:27 は `export_json(rows, {\"max_rows\": 2})` になっている。run_export を使うテスト (18行目) は CSV 形式しか通らない。",
      "verification": "このテストを {\"row_limit\": 2} に直し、run_export(rows, {\"format\": \"json\", \"max_rows\": \"2\"}) のテストを足すと、R1 を直す前は失敗することを確認できる。"
    }
  ]
}
