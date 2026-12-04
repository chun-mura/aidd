{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/search.cpp",
      "line": 23,
      "title": "先頭付近の一致で符号なし減算がアンダーフローする",
      "claim": "一致位置が radius より小さいと begin が巨大な値になり、抜粋を返す代わりに std::out_of_range が送出されます。",
      "evidence": "*pos と radius は std::size_t のため、減算は符号なしで行われます。std::max で 0 と比較してもアンダーフローを防げません。追加されたテストの snippet(notes, \"release\", 4) は一致位置が 4 のため、この境界条件を検出しません。",
      "verification": "snippet(\"abc\", \"a\", 1) を呼び出してください。期待値は \"ab\" ですが、begin が巨大な値となり text.substr が std::out_of_range を送出します。"
    }
  ]
}
