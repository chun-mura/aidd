{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Feed/FeedBuilder.php",
      "line": 17,
      "title": "下書きの位置によって items が JSON オブジェクトになる",
      "claim": "先頭や途中の下書きを除外すると配列キーに欠番が残り、items が従来の JSON 配列ではなくオブジェクトになります。配列を期待するモバイルアプリとの互換性が壊れます。array_values でキーを振り直す必要があります。",
      "evidence": "array_filter は元のキーを保持し、単一配列を渡した array_map もキーを保持します。例えば [下書き, 公開記事] はキーが [1] となり、json_encode は items を {\"1\":{...}} として出力します。変更前は $items[] で連番になっていました。追加テストは末尾の下書きだけなので、この変化を検出できません。",
      "verification": "先頭と途中に下書きを含む入力で、items が JSON 配列として出力され、公開記事の順序が維持されることを確認してください。現環境には php コマンドがなく、実行検証はできませんでした。"
    }
  ]
}
