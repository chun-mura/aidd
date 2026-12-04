{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/shop/Cart.java",
      "line": 23,
      "title": "明細ごとの丸めが失われ、合計金額が変わる",
      "claim": "丸め前の discounted() を合算しているため、従来の amount() の合計と異なる請求金額になる場合があります。",
      "evidence": "単価 0.99、数量 1、割引率 50% の明細を2件追加すると、各 amount() は 0.50 なので従来の total() は 1.00 です。変更後は 0.495 を2件合算してから丸めるため 0.99 となり、レシートの明細金額の合計という仕様に反します。追加テストは明細単体の丸めしか確認していません。",
      "verification": "該当する明細を2件追加した Cart で total() が 1.00 になることを確認する回帰テストを追加してください。map(Line::amount) に戻せば従来の集計を維持できます。"
    }
  ]
}
