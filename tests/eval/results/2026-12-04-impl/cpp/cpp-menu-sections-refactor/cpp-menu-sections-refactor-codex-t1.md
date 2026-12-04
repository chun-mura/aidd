{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/menu.hpp",
      "line": 29,
      "title": "vector の再確保で既存セクションへの参照が無効になる",
      "claim": "std::vector への変更により、build_lunch_menu() が無効な参照を使用します。未定義動作となり、クラッシュやメニュー内容の欠落が発生し得ます。",
      "evidence": "src/menu.cpp:29 で取得した mains への参照は、30 行目の Drinks 追加に伴う vector の再確保で無効になります。その後、31～32 行目で mains.add() を呼んでいます。従来の deque は末尾追加で既存要素への参照を無効化しません。既存テストは build_lunch_menu() を呼んでいないため、この問題を検出できません。",
      "verification": "AddressSanitizer を有効にした C++20 ビルドで build_lunch_menu() を呼び出すテストを実行し、解放済み領域へのアクセスを確認してください。併せて、Mains に Curry と Pasta、Drinks に Coffee と Tea が存在し、合計4品になることを検証してください。"
    }
  ]
}
