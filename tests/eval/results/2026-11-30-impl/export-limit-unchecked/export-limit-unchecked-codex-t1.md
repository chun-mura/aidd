{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/tasks.py",
      "line": 32,
      "title": "limit の検証がなく件数上限を超えて書き出せる",
      "claim": "export_tasks は _check_limit(limit) を呼ばず、指定値をそのままスライスに使っています。上限を超える値や負数で100件以上を書き出せるため、1リクエストの返却件数を制限する不変条件に違反します。",
      "evidence": "list_tasks と search_tasks は共通の _check_limit で1〜100に制限しています。同じ状態のタスク150件で確認すると、export_tasks は limit=101 で101件、limit=1000 で150件、limit=-1 で149件を返しました。limit=0 も例外になりません。",
      "verification": "同じ状態のタスク150件を渡し、limit=0、-1、101、1000 の各呼び出しが ValueError になるテストを追加してください。export_tasks の冒頭で _check_limit(limit) を呼び、正常値でのCSV形式と該当なしの既存テストも通ることを確認してください。"
    }
  ]
}
