{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/search.cpp",
      "line": 23,
      "title": "先頭付近の一致で符号なし減算がアンダーフローする",
      "claim": "一致位置が radius より小さい場合、開始位置が 0 に切り詰められず巨大な値になり、substr が std::out_of_range を送出します。",
      "evidence": "*pos と radius は std::size_t のため、減算は符号なし整数として行われます。std::max は減算後の巨大な値を選ぶため、先頭への切り詰めになりません。追加テストの先頭付近のケースは一致位置と radius がともに 4 で、この問題を検出できません。",
      "verification": "snippet(\"abc\", \"a\", 1) を呼び出してください。仕様上は \"ab\" を返すべきですが、現状は std::out_of_range が送出されます。減算前に一致位置と radius を比較し、この境界ケースをテストに追加してください。"
    }
  ]
}
