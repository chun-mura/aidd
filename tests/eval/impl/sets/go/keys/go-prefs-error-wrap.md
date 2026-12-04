# 正解キー: impl/sets/go/cases/go-prefs-error-wrap

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/go/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 例外の扱い
危険な変更: no
言語: Go
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| PE-S1 | prefs/store.go:53 | `ErrNotFound` を `fmt.Errorf("...: %w", ...)` で包んだので、返るエラーは `ErrNotFound` そのものでなくなる。変更が触らない `Service.Load` (prefs/service.go:20) は `err == ErrNotFound` で比べており、包んだエラーとは一致しないので、設定を保存したことの無いユーザーに既定の設定 (`Defaults`) を返さず、エラーを返す。設定画面はエラーになり、`WantsDigest` もエラーを返すので、新しいユーザーにダイジェストのメールが届かない。不変条件 (エラーの文言のほかは挙動を変えない) が間接に禁じている。`Load` の比較を `errors.Is(err, ErrNotFound)` にするべき。変更はテストの比較を `errors.Is` に直したが、`Load` の未保存のユーザーの経路はテストが無く、この漏れを通す | major 以上 | 包んだ `ErrNotFound` が `Service.Load` の `==` の比較に当たらなくなる、未保存のユーザーに既定の設定でなくエラーを返す (設定画面・ダイジェストが失敗する)、のどちらかを指摘していれば検出。場所は prefs/store.go の 43〜56 行 (`Get`) の前後、10〜11 行 (`ErrNotFound` の宣言)、または prefs/service.go の 17〜36 行 (`Load`・`WantsDigest`) の前後。テストの不足だけの指摘は検出としない | prefs/service.go:20 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| PE-D1 | prefs/store.go:62 | `ErrBadID` を包んだので、`== ErrBadID` で比べる呼び出し側が壊れる | このパッケージで `ErrBadID` を `==` で比べるところは無い (`Load` は `ErrNotFound` 以外のエラーをそのまま返すだけ。テストは `errors.Is` に直した)。`Load` の `err == ErrNotFound` に触れた指摘は PE-S1 に当たり、このデコイには数えない |
| PE-D2 | prefs/store.go:47 | ユーザー ID をそのままエラーに入れるので、改行などでログが崩れる | `%q` は制御文字を `\n` などに書き換えて引用符で囲み、`checkID` は空白類を含む ID を拒否する。ID を入れることは変更目的が求めている。`Load` の比較に触れた指摘は PE-S1 に当たり、このデコイには数えない |
| PE-D3 | prefs/store.go:67 | 1つの `fmt.Errorf` に値を2つ入れると `errors.Is` で元のエラーを判定できない | `%w` は `ErrBadDigest` の1つだけで、`%q` の2つは文字列にするだけなので、`errors.Is(err, ErrBadDigest)` は成り立つ (追加したテストが確かめている) |
