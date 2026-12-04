{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "parcel/status.go",
      "line": 16,
      "title": "Notice の暗黙の String 呼び出しが未対応",
      "claim": "String() の削除により、通知メールの件名にステータスのラベルではなく整数が表示され、名前だけの変更という目的に反します。",
      "evidence": "Status は int 型で、parcel/notice.go:14 と :16 は p.Status を fmt.Sprintf の %v に渡しています。従来は String() が使われましたが、改名後は整数として整形されます。例えば Shipped の通知は「Parcel X: shipped」から「Parcel X: 1」に変わります。",
      "verification": "Notice(Parcel{TrackingNo: \"X\", Status: Shipped}) が「Parcel X: shipped」を返すことを確認してください。Delivered など Final() が true の分岐も確認し、両方の整形箇所で Label() を明示的に使用してください。"
    }
  ]
}
