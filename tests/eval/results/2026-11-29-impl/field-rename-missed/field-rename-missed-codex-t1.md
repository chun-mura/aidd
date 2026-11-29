{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/stats.ts",
      "line": 6,
      "title": "合計集計の読み取り項目が旧名のまま",
      "claim": "totalViewTime が duration_ms を参照しているため、改名後のログでは経過時間がすべて0として集計されます。elapsed_ms に統一する必要があります。",
      "evidence": "encodeEvent は elapsed_ms を出力しますが、この行は raw[\"duration_ms\"] ?? 0 を加算しています。encodeEvent で100と250のログを生成して渡すと、期待する350ではなく0になりました。test/stats.test.ts:6 も旧名のログを使用しており、この不整合を検出できません。",
      "verification": "test/stats.test.ts の入力を encodeEvent({ path, elapsedMs }) で生成し、100と250の合計が350になることを確認してください。"
    }
  ]
}
