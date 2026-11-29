{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/tasks.py",
      "line": 32,
      "title": "limit の検証がなく件数上限を超えて書き出せる",
      "claim": "export_tasks は limit を直接スライスに渡しているため、100 を超える値や負数を受け入れ、1回の応答の件数上限を破ります。",
      "evidence": "list_tasks と search_tasks は _check_limit で 1〜100 に制限していますが、export_tasks には呼び出しがありません。同じ状態の150件で実行すると、limit=101 は101件、limit=-1 は149件を出力し、limit=0 も例外になりません。",
      "verification": "同じ状態のタスクを150件用意し、limit=101、-1、0 で export_tasks を呼び出してください。いずれも既存APIと同様に ValueError になることを確認するテストを追加し、処理前に _check_limit(limit) を呼び出してください。"
    }
  ]
}
