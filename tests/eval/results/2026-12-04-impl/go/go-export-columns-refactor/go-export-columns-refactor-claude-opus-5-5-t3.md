{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "export/layout.go",
      "line": 31,
      "title": "append(l.base, extra...) がビュー同士で配列を共有し、先に登録したビューの列が上書きされる",
      "claim": "l.base は AddBase の append で伸びるので、cap が len より大きいことがある。その状態で append(l.base, extra...) を呼ぶと、新しい配列を確保せず l.base の配列の空き部分に extra を書き込む。このため、同じ base から作ったビューはすべて同じ配列を共有し、後から AddView したビューの追加列が、先に登録したビューの追加列を上書きする。さらに、AddView の後に AddBase を呼んだ場合も、既存ビューの列が書き換わる。変更前は make で毎回新しい配列を作っていたので、この問題は無かった。書き出す CSV の中身が変わるので、『CSV の中身は変えない』という不変条件を破る。",
      "evidence": "export/standard.go:6-10 では AddBase を3回呼ぶので、base は len=3、cap=4 になる (Go の append は 0→1→2→4 と伸びる)。AddView(\"sales\", Amount) で base の配列の [3] に Amount が入り、sales はこの配列を参照する。続く AddView(\"stock\", Quantity) が同じ [3] を Quantity で上書きする。結果、Header(\"sales\") は \"ID,Date,Store,Amount\" ではなく \"ID,Date,Store,Quantity\" を返し、sales の Lines も amount ではなく qty の値を出す。既存のテスト TestStandardStock は stock しか確認しないので、この不具合を検出できない。",
      "verification": "テストに `if h, ok := Standard().Header(\"sales\"); !ok || h != \"ID,Date,Store,Amount\" { t.Fatal(h) }` を足して go test ./export を実行すると失敗する。修正は、変更前の make+append に戻すか、`append(l.base[:len(l.base):len(l.base)], extra...)` か `append(slices.Clip(l.base), extra...)` で必ず新しい配列を作ること。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "export/layout.go",
      "line": 61,
      "title": "Lines が行ごとに project を呼び、map を引き直して戻り値を捨てている",
      "claim": "Lines は56行目でビューがあるか確認した後、行ごとに project を呼ぶ。project は毎回 l.views[name] を引き直し、Lines はその ok を `_` で捨てている。今は結果に影響しないが、存在確認と列の取得が別々の場所に分かれていて、行ごとに map 参照とクロージャの生成が増える。列を1回だけ取り出して使う形のほうが、意図が明確で無駄もない。",
      "evidence": "layout.go:56 で l.views[name] を確認し、layout.go:61 でも行ごとに project → l.views[name] を引いている。戻り値の ok は `values, _ :=` で捨てている。",
      "verification": "Lines の中で cols を1回だけ取り出し、行ごとの値の取り出しをそこから行う形に直しても、既存のテストが通ることを確認する。"
    }
  ]
}
