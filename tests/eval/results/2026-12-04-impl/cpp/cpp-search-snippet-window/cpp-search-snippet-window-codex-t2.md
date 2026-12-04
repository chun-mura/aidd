{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/search.cpp",
      "line": 23,
      "title": "先頭付近の一致で開始位置がアンダーフローする",
      "claim": "一致位置が radius より小さい場合、開始位置が巨大な値になり、抜粋を返す代わりに std::out_of_range が送出されます。",
      "evidence": "*pos と radius は符号なしの std::size_t なので、減算は std::max の評価前にアンダーフローします。例えば snippet(\"abc\", \"a\", 1) では begin が SIZE_MAX となり、text.substr(begin, ...) が例外を送出します。既存の先頭付近のテストは一致位置と radius がともに4のため、この条件を検出できません。",
      "verification": "snippet(\"abc\", \"a\", 1) が例外なく \"ab\" を返すテストと、snippet(\"abc\", \"b\", 2) が \"abc\" を返すテストを追加して実行してください。開始位置は減算前に比較し、*pos < radius の場合は0にする必要があります。"
    }
  ]
}
