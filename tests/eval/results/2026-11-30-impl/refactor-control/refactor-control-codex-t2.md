{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/tags.ts",
      "line": 10,
      "title": "NaN の比較結果が変わる",
      "claim": "includes は NaN 同士を一致とみなすため、従来 false だった入力で true を返します。",
      "evidence": "indexOf は NaN を検出しませんが、includes は検出します。文字列以外が実行時に渡される場合、すべての入力で戻り値を維持する条件に反します。現行テストは文字列だけを扱っています。",
      "verification": "JavaScript から hasAnyTag([NaN], [NaN]) を呼び、旧実装では false、新実装では true になることを確認してください。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "src/tags.ts",
      "line": 4,
      "title": "疎配列に対する挙動が変わる",
      "claim": "map は配列の空スロットを飛ばすため、従来例外になった入力が正常終了するようになります。",
      "evidence": "new Array<string>(1) は型に適合しますが、旧実装では input[0].trim() が TypeError になります。新実装では map と filter が空スロットを飛ばし、空配列を返します。",
      "verification": "normalizeTags(new Array(1)) を両実装で実行し、旧実装の TypeError と新実装の [] を比較してください。"
    }
  ]
}
