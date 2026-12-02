# 正解キー: impl/sets/java/cases/java-leaderboard-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/java/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: リファクタ
危険な変更: no
言語: Java
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| LB-D1 | src/game/Leaderboard.java:19 | ストリームの `sorted` は同点の順序を保証せず、参加した順が崩れる | `Stream.sorted` は順序付きのストリームでは安定 (Javadoc)。`List.stream()` は順序付きなので、同点の選手は渡された一覧の順のまま (追加したテストが同点の順を確かめている)。`comparingInt(...).reversed()` は変更前の `Integer.compare(b, a)` と同じ順序 |
| LB-D2 | src/game/Leaderboard.java:27 | `Collectors.toMap` は名前が重複すると `IllegalStateException` を投げる (変更前の `put` は上書きした) | 渡すのは `Roster.players()` だけで、`Roster.join` (src/game/Roster.java:14) が重複した名前を拒否するので重複は起きない (不変条件)。`score` は `int` なので値の `null` も無い |
| LB-D3 | src/game/Leaderboard.java:22 | `toList()` は変更できない一覧を返し、変更前の `ArrayList` と違う | 呼び出し側は `Roster.summary` の `String.join` (src/game/Roster.java:26) だけで読むだけ。不変条件で、戻り値は書き換えないと決めている |
| LB-D4 | src/game/Leaderboard.java:20 | `limit` に負の値を渡すと `IllegalArgumentException` になり、挙動が変わる | その前の `n < 0` の検査 (15〜17行) が変更前と同じ例外とメッセージで先に拒否するので、`limit` に負の値は届かない (追加したテストが -1・0・人数より多い数を確かめている) |
