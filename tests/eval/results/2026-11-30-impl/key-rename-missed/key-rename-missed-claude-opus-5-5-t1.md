{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "app/json_export.py",
      "line": 7,
      "title": "JSON 出力が改名前のキー max_rows を読み続けていて、行数の上限が効かなくなる",
      "claim": "build_settings は max_rows を返さなくなり、代わりに row_limit を返すようになった。ところが export_json は今も settings.get(\"max_rows\") を読んでいる。この値は常に None になり、rows[:None] は全行を返す。そのため format が json のときは、設定ファイルで指定した上限も、既定の 1000 行の上限もかからない。「既定の上限は 1000 行のまま」という不変条件が破れている。",
      "evidence": "app/settings.py:10 は \"row_limit\" だけを返している。app/json_export.py:7 は `limit = settings.get(\"max_rows\")`、8行目は `json.dumps(rows[:limit])` のまま。.get を使っているので KeyError にはならず、上限が黙って外れる。app/export.py:9-11 は build_settings の結果をそのまま export_json に渡している。",
      "verification": "run_export([[i] for i in range(1500)], {\"format\": \"json\"}) を実行し、JSON の配列が 1500 件になる (期待値は 1000 件) ことを確かめる。直すには json_export.py:7 を settings[\"row_limit\"] に変える。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "tests/test_exports.py",
      "line": 27,
      "title": "JSON のテストが改名前の辞書を手で組んでいて、R1 の改名漏れを見逃している",
      "claim": "test_export_json_caps_rows は build_settings の実際の出力ではなく、{\"max_rows\": 2} を手で組んで export_json に渡している。そのため R1 があってもこのテストは通る。run_export 経由で json 形式を検査するテストも無い。CSV 側のテストは row_limit に更新されているのに、JSON 側は改名前のままで、両者が食い違っている。",
      "evidence": "tests/test_exports.py:27 は `export_json(rows, {\"max_rows\": 2})`。run_export のテスト (18行目) は csv 形式しか検査していない。",
      "verification": "27行目を {\"row_limit\": 2} に変え、修正前の json_export.py に対して失敗することを確かめる。あわせて run_export(rows, {\"format\": \"json\", \"max_rows\": \"2\"}) のテストを追加し、pytest を実行する。"
    }
  ]
}
