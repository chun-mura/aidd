{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/audit/UsageReport.java",
      "line": 17,
      "title": "UsageReport が旧キー user を読み続けており、改名が漏れている",
      "claim": "変更後の AuditLog は操作した人を actor= で書く。一方、UsageReport.countByUser はまだ fields.getOrDefault(\"user\", \"(unknown)\") で値を取っている。このため新しい形式の行はすべて \"(unknown)\" に集計され、月次の利用レポートが人ごとに分かれなくなる。既存のログも、リリース前の移行で actor に書き換える方針なので、移行後はすべての行が (unknown) になる。",
      "evidence": "AuditEvent.toFields は fields.put(\"actor\", user) で書く (src/audit/AuditEvent.java:11)。UsageReport.java:17 は fields.getOrDefault(\"user\", \"(unknown)\") のまま。リポジトリ全体を grep すると、文字列キー \"user\" を読んでいる箇所はここだけ残っている。",
      "verification": "UsageReport.countByUser(List.of(AuditLog.line(new AuditEvent(\"ann\",\"login\",\"web\")))) を実行すると {(unknown)=1} が返り、{ann=1} にならないことを確かめる。修正では getOrDefault のキーを \"actor\" に変える。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "test/audit/AuditTest.java",
      "line": 27,
      "title": "reportCountsPerUser のテストデータが旧形式のままで、漏れを検出できない",
      "claim": "reportCountsPerUser の入力は手書きの \"user=ann ...\" 行のままになっている。そのため UsageReport の改名漏れ (R1) があってもテストが通ってしまう。テストが、実際に書かれる形式 (actor=) と食い違っている。",
      "evidence": "AuditTest.java:27-29 の行はすべて \"user=...\" で始まる。この差分では lineWritesTheFieldsInOrder と parseReadsALine だけが actor に更新され、reportCountsPerUser の入力は更新されていない。",
      "verification": "テストの入力を \"actor=ann action=login target=web\" などに書き換えるか、AuditLog.line(new AuditEvent(...)) で行を作るようにする。UsageReport を直す前は失敗し、直した後に通ることを確かめる。"
    }
  ]
}
