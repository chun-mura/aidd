{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/warehouse.cpp",
      "line": 28,
      "title": "移動失敗時に移動元の在庫が減ったままになる",
      "claim": "移動先の検証より先に移動元の数量を減らしているため、移動先が上限を超える場合や存在しない場合、例外が投げられても移動元の数量が復元されません。",
      "evidence": "28行目の take は37行目で在庫を減らします。その後の put が41行目で std::out_of_range、または43行目で std::length_error を投げても復元処理がありません。これは「失敗時はどの棚の数量も変えない」という不変条件に違反します。既存テストは移動先の異常を検証していません。",
      "verification": "Aに10個、Bに50個を入れ、move(\"A\", \"B\", 1) を呼びます。std::length_error 後にAが9個になってしまいます。また、Aに10個ある状態で存在しない棚へ1個移動すると、std::out_of_range 後にAが9個になります。いずれもAが10個のままであることを確認するテストを追加してください。"
    }
  ]
}
