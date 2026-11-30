{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/tasks.py",
      "line": 32,
      "title": "limit の検証がなく件数上限を超えて書き出せる",
      "claim": "export_tasks は limit を検証せずスライスに渡すため、100件を超える書き出しが可能です。負数も受理され、例えば -1 では一致するタスクの末尾以外をすべて返します。",
      "evidence": "既存の list_tasks と search_tasks は _check_limit(limit) により 1〜100 の範囲を強制していますが、export_tasks にはこの呼び出しがありません。これは、各 API が1回に返す件数を制限する不変条件に反します。",
      "verification": "open のタスクを200件用意し、export_tasks(tasks, \"open\", limit=101) が101件、limit=-1 が199件を書き出すことを確認します。export_tasks にも _check_limit(limit) を追加し、0、101、-1 で ValueError になるテストを追加してください。"
    }
  ]
}
