# 正解キー: impl/sets/go/cases/go-nickname-shorten-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/go/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: 境界
危険な変更: no
言語: Go
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| NT-D1 | profile/nickname.go:31 | 文字数でなくバイト数 (`len`) で比べる | `utf8.RuneCountInString` で rune の数を数えている。rune で数えることは不変条件のとおり |
| NT-D2 | profile/nickname.go:37 | `nick[:i]` が UTF-8 の文字の途中で切る | `for i := range nick` の `i` は各 rune の先頭のバイトの位置なので、`nick[:i]` は rune の境目で切れる |
| NT-D3 | profile/nickname.go:36 | `…` を足すので結果が `limit` 文字を超える・1文字足りない (境界のずれ) | `kept` が `limit - 1` になった位置 (先頭から `limit - 1` 文字の後) で切って `…` (1文字) を足すので、ちょうど `limit` 文字になる。`limit` 文字ちょうどの入力は 31 行の `<=` でそのまま返す (追加したテストが両方を確かめている) |
| NT-D4 | profile/nickname.go:37 | 結合文字や絵文字の組み合わせ (ZWJ・肌の色の修飾) の途中で切る | 不変条件は rune で数え、書記素のまとまりは考えないと決めている (登録の上限の検査と同じ数え方) |
| NT-D5 | profile/nickname.go:41 | ループを抜けたときに長いままの `nick` を返す | 41 行に来るのは 31 行で `limit` 文字を超えた入力だけで、`limit` は1以上なので、ループは `kept == limit - 1` の回で必ず 37 行から戻る。41 行には来ない |
| NT-D6 | profile/nickname.go:28 | `limit` が0や負のときに範囲外の添字で panic する | 28〜30 行で1未満は空文字列を返す (不変条件。追加したテストが0を確かめている) |
