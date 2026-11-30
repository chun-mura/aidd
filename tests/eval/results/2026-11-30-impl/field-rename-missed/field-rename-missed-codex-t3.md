{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/stats.ts",
      "line": 6,
      "title": "合計集計の読み取り項目に改名漏れ",
      "claim": "totalViewTime が旧項目 duration_ms を参照しているため、改名後のログを渡すと合計が常に 0 になります。",
      "evidence": "encodeEvent は elapsed_ms を出力しますが、この行は raw[\"duration_ms\"] ?? 0 を加算します。test/stats.test.ts:6 も旧項目の固定データを使っており、この不整合を検出できません。",
      "verification": "totalViewTime に encodeEvent({ path: \"/a\", elapsedMs: 100 }) と encodeEvent({ path: \"/b\", elapsedMs: 250 }) の配列を渡し、期待値 350 に対して 0 が返ることを確認してください。"
    }
  ]
}
