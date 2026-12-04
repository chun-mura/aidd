{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/Feed/FeedBuilder.php",
      "line": 17,
      "title": "下書きの位置によって items が JSON オブジェクトになる",
      "claim": "公開記事より前に下書きがあると、items が配列ではなくオブジェクトになり、配列として読むモバイルアプリの契約を壊します。",
      "evidence": "array_filter は元のキーを保持し、単一配列への array_map もキーを保持します。例えば [下書き, 公開記事] はキーが [1] となり、JSON は {\"items\":{\"1\":{...}}} になります。旧実装の $items[] は連続したキーを生成していました。追加テストは下書きが末尾だけなので、この変更を検出できません。",
      "verification": "[下書き, 公開記事] と [公開記事, 下書き, 公開記事] を入力し、items が JSON 配列で公開記事の順序も維持されることを確認してください。array_values でキーを振り直すと解消できます。なお、この環境には php がなく実行確認はできませんでした。"
    }
  ]
}
