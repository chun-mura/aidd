{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "app/slugs.py",
      "line": 8,
      "title": "デフォルトの長さ制限が既存の記事 path を変更する",
      "claim": "max_length を省略した呼び出しにも40文字の制限が適用され、長いタイトルの既存 slug と article_path が変わります。保存済みの path で記事を引くという不変条件に違反します。",
      "evidence": "article_path は28行目で slugify(title) を呼びます。例えばタイトルが 'a' の41文字連続の場合、変更前は41文字の slug でしたが、変更後は22行目で40文字に切られます。既存テストは短いタイトルだけなので、この互換性の破壊を検出できません。",
      "verification": "article_path(7, 'a' * 41) が '/articles/7/' + 'a' * 41 と一致することを確認する回帰テストを追加すると、現実装では失敗します。省略時は長さ無制限にし、共有用の呼び出しだけ明示的に制限してください。"
    }
  ]
}
