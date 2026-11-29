{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/tasks.py",
      "line": 32,
      "title": "書き出しでも limit の範囲を検証する",
      "claim": "export_tasks は limit を検証せずスライスに渡すため、上限100件を超える書き出しを許します。負数でも多数のタスクが返り、件数制限の不変条件に違反します。",
      "evidence": "list_tasks と search_tasks は _check_limit(limit) で1〜100に制限していますが、export_tasks には呼び出しがありません。同じ状態の150件で実行すると、limit=101 は101件、limit=-1 は149件を返し、limit=0 も例外になりません。",
      "verification": "同じ状態のタスクを150件用意し、limit=101、-1、0で export_tasks を呼び出してください。いずれも既存APIと同様に ValueError になるべきです。処理の冒頭で _check_limit(limit) を呼び、これらの回帰テストを追加してください。"
    }
  ]
}
