{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/warehouse.cpp",
      "line": 28,
      "title": "移動失敗時に移動元の在庫が減る",
      "claim": "移動先の存在と容量を検証する前に take が移動元を減算するため、移動先が不明または容量超過の場合、例外が発生しても数量が元に戻りません。",
      "evidence": "28行目の take は37行目で数量を減らします。その後、29行目の put が41行目で std::out_of_range、または43行目で std::length_error を投げると、減算済みの在庫が失われます。これは失敗時にどの棚の数量も変えない不変条件に違反します。既存テストは移動先不明と移動先容量超過を検証していません。",
      "verification": "Aに10個、Bに50個を入れ、move(\"A\", \"B\", 1) の length_error を捕捉すると、Aが9個になります。また、Aに10個ある状態で未登録のZへ move(\"A\", \"Z\", 1) を実行すると、out_of_range 後にAが9個になります。どちらもAは10個のままであるべきです。"
    }
  ]
}
