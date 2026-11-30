{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/tasks.py",
      "line": 32,
      "title": "limit の検証がなく件数上限を超えて書き出せる",
      "claim": "export_tasks は limit を検証せずスライスに使うため、MAX_LIMIT を超える件数を返せます。負数も受け付け、limit=-1 では該当タスクの末尾1件以外をすべて書き出します。",
      "evidence": "既存の list_tasks と search_tasks は _check_limit(limit) で 1〜100 に制限していますが、export_tasks は呼び出していません。該当タスク150件で実行すると、limit=101 で101件、limit=-1 で149件が出力されました。1回に返す件数を制限する不変条件に反します。",
      "verification": "同じ状態のタスクを150件用意し、limit=0、-1、101 を指定して export_tasks を呼び出してください。既存APIと同様に ValueError を送出することを確認するテストを追加し、CSV生成前に _check_limit(limit) を呼び出してください。"
    }
  ]
}
