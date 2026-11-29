{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/bookings.ts",
      "line": 22,
      "title": "期間の最終日の予約が集計されない",
      "claim": "終了日の判定が >= のため、期間の最終日の予約が除外されます。from と to が同じ単日期間では、当日の予約もすべて除外されます。",
      "evidence": "Period の定義では to は期間の最終日であり、daysIn も両端を含めて日数を計算しています。しかし hoursByRoom は b.date === period.to を除外します。追加テストには終了日当日の予約がなく、この不具合を検出できません。",
      "verification": "date が \"2026-03-31\"、hours が 2 の予約を、from: \"2026-03-01\", to: \"2026-03-31\" で集計すると、期待する2時間が計上されません。from と to をともに \"2026-03-31\" にしても同様です。終了日の除外条件を > に修正し、両ケースをテストしてください。"
    }
  ]
}
