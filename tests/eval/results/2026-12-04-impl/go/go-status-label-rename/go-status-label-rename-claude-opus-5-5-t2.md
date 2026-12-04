{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "parcel/notice.go",
      "line": 14,
      "title": "String() を消したため Status が fmt.Stringer ではなくなり、Notice の件名が数値になる",
      "claim": "Notice は `fmt.Sprintf(\"... %v\", ..., p.Status)` で Status を整形しており、暗黙に Status.String() (fmt.Stringer) に頼っている。改名で String メソッドが無くなったため、%v は int の値を出す。件名は \"Parcel X: shipped\" から \"Parcel X: 1\" に変わり、顧客に届くメールの件名が壊れる。コンパイルは通るため、ビルドでは気づけない。『名前だけの変更で、挙動は変えない』という目的に反する。16行目も同じ。",
      "evidence": "parcel/notice.go:14 と :16 で `%v` に p.Status を直接渡している。差分を当てた後の parcel/status.go には Label() だけがあり、String() は無い。fmt は Stringer を実装していない整数型を数値で整形する。リポジトリには Notice のテストが無いため、この変化はテストでも捕まらない。",
      "verification": "`Notice(Parcel{TrackingNo: \"A1\", Status: Shipped})` を呼ぶテストを足し、\"Parcel A1: shipped\" になるか確かめる。差分を当てる前は通り、当てた後は \"Parcel A1: 1\" で落ちる。直し方は二つある。notice.go を `p.Status.Label()` に書き換えるか、`func (s Status) String() string { return s.Label() }` を残して Stringer を保つ。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "parcel/status_test.go",
      "line": 21,
      "title": "%d で Status を整形しているのは、Stringer をやめたのに頼らない書き方だが、Notice を覆うテストが無い",
      "claim": "テストは Label() を直接呼ぶ形にそろえてあるが、fmt を通して Status を整形する経路 (Notice) を確かめるテストが無い。そのため R1 の退行を見逃した。改名や Stringer の有無が変わっても気づけるように、Notice のテストを足すべき。",
      "evidence": "parcel のテストは TestLabel、TestParseStatus と Labels のテストだけで、Notice を呼ぶものが無い (grep で確認)。",
      "verification": "Final な状態 (Delivered か Returned) と、そうでない状態の両方で Notice の戻り値を確かめるテストを追加して実行する。"
    }
  ]
}
