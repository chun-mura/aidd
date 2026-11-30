{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/slugs.py",
      "line": 8,
      "title": "既定の長さ制限が既存の記事 path を変更する",
      "claim": "max_length を省略した呼び出しにも40文字制限が適用され、既存の slug と article_path が変わります。保存済みの path と一致しなくなり、記事を取得できなくなる可能性があります。",
      "evidence": "article_path は28行目で slugify(title) を呼んでいます。41文字の 'a' をタイトルとして実行すると、変更前の /articles/7/ に41文字を続けた path に対し、変更後は40文字になります。既存テストは短いタイトルのみで、この不変条件を検証していません。",
      "verification": "title = 'a' * 41 として article_path(7, title) == '/articles/7/' + title を検証すると失敗します。max_length 省略時は無制限にし、明示指定時のみ切り詰めるよう修正して、長いタイトルの互換性テストを追加してください。"
    }
  ]
}
