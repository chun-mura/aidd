{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "parcel/status.go",
      "line": 16,
      "title": "通知件名で使う暗黙の String 呼び出しが未対応",
      "claim": "String() の削除によって、Notice が返すメール件名のステータスがラベルから整数に変わります。名前だけの変更という目的に反します。",
      "evidence": "parcel/notice.go の14行目と16行目は p.Status を fmt.Sprintf の %v に渡しています。変更前は fmt.Stringer の String() によりラベルが表示されましたが、変更後は整数として表示されます。例えば Shipped は shipped ではなく 1 になります。両箇所で p.Status.Label() を渡す必要があります。",
      "verification": "Notice(Parcel{TrackingNo: \"ABC\", Status: Shipped}) が \"Parcel ABC: shipped\"、Returned の場合が \"Parcel ABC: returned (no further updates)\" を返すことを確認してください。現状ではそれぞれ 1 と 3 が表示されます。"
    }
  ]
}
