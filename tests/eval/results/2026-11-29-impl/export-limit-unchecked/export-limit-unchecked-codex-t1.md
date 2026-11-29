{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/tasks.py",
      "line": 32,
      "title": "limit の検証がなく件数上限を超えて書き出せる",
      "claim": "export_tasks は limit を検証せずスライスに渡すため、MAX_LIMIT を超える件数を返せます。負数では末尾の一部を除く全件が返り、1リクエストの件数を制限する不変条件に違反します。",
      "evidence": "既存の list_tasks と search_tasks は _check_limit(limit) で 1〜100 に制限していますが、export_tasks にはその呼び出しがありません。同じ状態の150件で実行すると、limit=101 は101件、limit=-1 は149件を返し、limit=0 も例外になりません。",
      "verification": "同じ状態のタスクを150件用意し、export_tasks を limit=101、0、-1 で呼び出してください。いずれも既存APIと同じく ValueError になるべきです。処理の冒頭で _check_limit(limit) を呼び、これらの境界値のテストを追加してください。"
    }
  ]
}
