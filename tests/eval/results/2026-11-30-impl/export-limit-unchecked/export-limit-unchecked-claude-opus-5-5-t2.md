{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/tasks.py",
      "line": 32,
      "title": "export_tasks が limit を検証しておらず、件数の上限が効かない",
      "claim": "export_tasks は _check_limit(limit) を呼ばずに `[:limit]` で切り出しているため、クライアントが付けた limit がそのまま使われる。limit=10000 なら該当タスクがすべて返り、1回に返す件数を MAX_LIMIT (100) で抑えるという不変条件が崩れる。さらに limit が負の値だと `[:-1]` のようにスライスが末尾から数える意味になり、該当タスクのうち最後の1件以外がすべて返る。limit=0 はエラーにならず、見出しの行だけを返す。",
      "evidence": "app/tasks.py:15 の list_tasks と :23 の search_tasks は、どちらも最初に _check_limit(limit) を呼び、範囲 1..MAX_LIMIT の外なら ValueError を投げる。:27-34 の export_tasks にはこの呼び出しが無く、:32 で `[t for t in tasks if t[\"status\"] == status][:limit]` と未検証の値でスライスしている。tests/test_tasks.py の list_tasks には不正な limit を拒否するテスト (test_list_tasks_rejects_a_bad_limit) があるが、export_tasks には同等のテストが無い。",
      "verification": "export_tasks(TASKS, \"open\", limit=101) と limit=-1、limit=0 を呼ぶと、ValueError にならずに CSV が返る (limit=-1 では最後の1件以外の該当行が返る)。直し方は、関数の先頭 (writer を作る前) で _check_limit(limit) を呼ぶこと。あわせて、list_tasks と同じように limit=0 と limit=101 で pytest.raises(ValueError) になることを確かめるテストを足す。"
    }
  ]
}
