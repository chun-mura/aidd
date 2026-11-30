{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/catalog.js",
      "line": 28,
      "title": "pageSize の検証が欠落している",
      "claim": "API が数値化して渡す pageSize が無検証のため、最大50件の制限を超えたり、負数で意図しない範囲の商品を返したりします。checkPageSize(pageSize) を呼ぶ必要があります。",
      "evidence": "MAX_PAGE_SIZE は API の応答上限として50を定義し、listProducts は checkPageSize を呼んでいます。searchProducts では呼ばれておらず、100件の商品に空検索語を指定すると、pageSize: 51 で51件、pageSize: -1 で99件を返すことを確認しました。既存テスト4件は通りますが、この検証は含まれていません。",
      "verification": "100件の商品を用意し、searchProducts(products, \"\", { pageSize: 51 }) と pageSize: -1 を実行してください。修正後は、0・負数・小数・51以上・NaN・Infinity に対して RangeError が発生することを確認してください。"
    }
  ]
}
