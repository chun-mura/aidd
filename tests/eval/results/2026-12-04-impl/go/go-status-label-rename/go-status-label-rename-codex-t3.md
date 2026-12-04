{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "parcel/status.go",
      "line": 16,
      "title": "Stringer経由の通知表示が数値に変わる",
      "claim": "StringをLabelへ改名するとStatusがfmt.Stringerを実装しなくなり、Noticeのメール件名に表示される状態がラベルから整数に変わります。Noticeの両分岐でLabel()を明示的に呼ぶ必要があります。",
      "evidence": "parcel/notice.goの14行目と16行目は、p.Statusをそのままfmt.Sprintfの%vへ渡しています。変更前はString()によって「shipped」「returned」と表示されましたが、変更後は基底型intの値「1」「3」が表示されます。",
      "verification": "Notice(Parcel{TrackingNo: \"ABC\", Status: Shipped})が「Parcel ABC: shipped」を返し、Returnedの場合は「Parcel ABC: returned (no further updates)」を返すことを確認してください。現状ではそれぞれ状態が1、3になります。"
    }
  ]
}
