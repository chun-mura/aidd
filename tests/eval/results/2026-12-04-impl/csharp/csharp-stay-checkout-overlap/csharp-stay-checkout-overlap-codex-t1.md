{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Hotel/Stay.cs",
      "line": 34,
      "title": "チェックアウト当日の次の予約を誤って拒否する",
      "claim": "境界の比較が <= のため、チェックアウト日と次のチェックイン日が同じ予約を重複と判定し、不変条件に反して拒否します。両方の比較を < にする必要があります。",
      "evidence": "3月1日チェックイン・3月5日チェックアウトの既存予約に、3月5日チェックイン・3月7日チェックアウトの予約を照合すると、両条件が true になり、Book が InvalidOperationException を送出します。追加テストは日程に空きがあるケースだけで、この境界を検証していません。",
      "verification": "上記2件を順に Book し、例外なく Stays.Count が2になることを確認してください。予約を逆順に登録する場合も同様に確認してください。"
    }
  ]
}
