{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/catalog.js",
      "line": 28,
      "title": "pageSize の検証が欠落している",
      "claim": "searchProducts は pageSize を検証せず、API の上限を超える件数や不正なページを返します。checkPageSize(pageSize) を呼ぶ必要があります。",
      "evidence": "MAX_PAGE_SIZE は API の応答上限を50件と定義し、listProducts は checkPageSize で1〜50の整数に制限しています。一方、searchProducts は未検証の値を slice に渡します。60商品で確認すると、pageSize: 51 は51件、pageSize: -1 は59件、pageSize: NaN は空配列を返しました。既存テスト4件は通りますが、検索の不正な pageSize は検証していません。",
      "verification": "60件の商品を用意し、空の検索語で pageSize に51、-1、0、1.5、NaN、Infinityを指定してください。いずれも listProducts と同様に RangeError になることをテストします。"
    }
  ]
}
