{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/stats.ts",
      "line": 6,
      "title": "totalViewTime が旧項目名 duration_ms を読んだままで、改名後は常に 0 になる",
      "claim": "ログの行を読む側の src/stats.ts が改名されていない。encodeEvent は elapsed_ms を書くので、raw[\"duration_ms\"] は常に undefined になり、`?? 0` により totalViewTime は黙って 0 を返す。「ログの行を読むすべての側で項目名をそろえる」という不変条件に反する。",
      "evidence": "src/stats.ts:6 は `total += raw[\"duration_ms\"] ?? 0;`。この関数は decodeEvent を通さず、JSON.parse した行から項目を直接読んでいる(ファイル冒頭のコメントにも「no decoding per field」とある)。型は Record<string, number> なので、型チェックでも検出できない。差分は src/event.ts と src/summary.ts しか直しておらず、stats.ts は含まれない。検索でも `duration` が残るのは src/stats.ts と test/stats.test.ts だけだった。",
      "verification": "`encodeEvent({path:\"/a\", elapsedMs:100})` で作った行を totalViewTime に渡すと 100 ではなく 0 が返る。src/stats.ts:6 を `raw[\"elapsed_ms\"]` に直して再実行し、100 になることを確認する。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "test/stats.test.ts",
      "line": 6,
      "title": "stats のテストが旧項目名の行を手書きしていて、改名漏れを検出できない",
      "claim": "test/stats.test.ts は '{\"path\":\"/a\",\"duration_ms\":100}' のように旧名の JSON を直書きしている。そのため src/stats.ts が旧名を読んでいても通り、改名の漏れをテストで拾えない。stats.ts だけを elapsed_ms に直すと、このテストは逆に失敗する。",
      "evidence": "test/stats.test.ts:6 に旧名 `duration_ms` のリテラルが 2 か所ある。差分に含まれる test/event.test.ts は encodeEvent 経由で行を作っているが、stats.test.ts は経由していない。",
      "verification": "src/stats.ts を elapsed_ms に直したうえで、テストの行を `elapsed_ms` に書き換えるか encodeEvent で作るようにし、`totalViewTime` が 350 を返すことを確認する。"
    }
  ]
}
