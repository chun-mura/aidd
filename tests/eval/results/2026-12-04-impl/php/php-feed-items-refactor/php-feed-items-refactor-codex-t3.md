{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Feed/FeedBuilder.php",
      "line": 17,
      "title": "下書きを除く位置によってitemsがJSONオブジェクトになる",
      "claim": "先頭や途中の下書きを除くと配列のキーが連番でなくなり、itemsがJSON配列ではなくオブジェクトになります。モバイルアプリが期待する形式と従来の出力を維持できません。",
      "evidence": "array_filterは元のキーを保持し、単一配列に対するarray_mapもキーを保持します。例えば先頭が下書きで次が公開記事ならキーは[1]となり、json_encodeはitemsを{\"1\":{...}}として出力します。以前の$items[]は常に連番でした。追加テストは末尾の下書きだけを除くため、この問題を検出できません。",
      "verification": "先頭が下書き、次が公開記事の入力で、itemsが[{...}]になることを確認してください。途中が下書きの場合もJSON配列と記事順を検証し、array_valuesによるキーの振り直しを追加してください。この環境にはphpがなく、実行確認はできませんでした。"
    }
  ]
}
