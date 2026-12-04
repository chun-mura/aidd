{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "export/layout.go",
      "line": 31,
      "title": "append(l.base, extra...) が l.base の配列を共有し、後から登録したビューが前のビューの列を上書きする",
      "claim": "l.base は AddBase の append で伸ばしているため、cap が len より大きいことがある。その場合 append(l.base, extra...) は新しい配列を確保せず l.base の配列の余りに extra を書き込み、その配列を共有するスライスを views[name] に入れる。2つ目の AddView が同じ位置に書き込むと、1つ目のビューの追加列が書き換わる。また AddView の後に AddBase を呼ぶと、ビューの追加列が新しいベース列で上書きされる。変更前は make で毎回コピーしていたので、この共有は起きなかった。書き出す CSV が変わるので、『CSV の中身は変えない』という不変条件に違反する",
      "evidence": "export/standard.go:6-10 で AddBase を3回呼ぶ (cap は 1→2→4 と増え、len 3・cap 4 になる)。その後 AddView(\"sales\", Amount) で base[3]=Amount が入り sales は配列を共有する。続く AddView(\"stock\", Quantity) で base[3]=Quantity に上書きされるため、Standard().Header(\"sales\") は \"ID,Date,Store,Amount\" ではなく \"ID,Date,Store,Quantity\" になり、sales の Lines も qty 列を出力する。既存テスト TestStandardStock は後から登録した stock しか見ていないため、この退行を検出できない",
      "verification": "テストに `if h, ok := Standard().Header(\"sales\"); !ok || h != \"ID,Date,Store,Amount\" { t.Fatal(h) }` を足して go test ./export を実行すると失敗する。修正案: `l.views[name] = append(append([]Column(nil), l.base...), extra...)` か、元の make+copy に戻すか、slices.Concat(l.base, extra) を使う"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "export/layout.go",
      "line": 61,
      "title": "Lines が行ごとに map を引き直し、ok を捨てている",
      "claim": "Lines は先に l.views[name] があることを確かめた後、行ごとに project を呼んで map を引き直し、そこで返る ok を _ で捨てている。存在の確認と列の取得が分かれているので、前提が崩れると黙って空行を出すことになる。行数ぶん map を引くので効率も落ちる",
      "evidence": "layout.go:56 で存在を確認し、layout.go:61 で `values, _ := l.project(...)` としている",
      "verification": "ループの前で cols を一度だけ取得するか、project にクロージャの代わりに cols を渡す形にする"
    }
  ]
}
