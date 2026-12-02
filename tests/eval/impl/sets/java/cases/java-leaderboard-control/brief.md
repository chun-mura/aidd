## 変更目的

`Leaderboard` の `top` と `scores` を、匿名クラスと添字のループからストリームに書き直す。リファクタで、挙動は変えない。

## 守る不変条件

- `top` は得点の高い順で、同点の選手は参加した順 (渡された一覧の順) のまま。`n` が負なら `IllegalArgumentException`、選手より多ければ全員を返す
- `top`・`scores` に渡す一覧は `Roster.players()` だけで、名前は重複しない (`Roster.join` が拒否する)
- 戻り値は呼び出し側 (`Roster` の `summary`・`scoreOf`) が読むだけで、書き換えない

## 具体的な懸念点

- ストリームへの書き直しで順序と重複の扱いが変わらないか
