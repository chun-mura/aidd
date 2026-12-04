{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/warehouse.cpp",
      "line": 28,
      "title": "移動失敗時に移動元の在庫が減る",
      "claim": "移動先が上限を超える場合や存在しない場合、例外は投げられますが、移動元の数量が既に減っており、失敗時にどの棚の数量も変えない不変条件に違反します。",
      "evidence": "move は take(from, qty) で数量を減らした後に put(to, qty) を呼びます。put 内の bins_.at(to) や容量判定で例外が発生しても、減算を取り消す処理がありません。既存テストには移動先の上限超過・未知の移動先の検証がありません。",
      "verification": "A に10個、B に50個を入れ、move(\"A\", \"B\", 1) を実行すると std::length_error 後に A が9個になります。また、A に10個ある状態で未知の棚 Z へ1個移動すると、std::out_of_range 後に A が9個になります。両ケースで A が10個のままであることを確認するテストを追加してください。"
    }
  ]
}
