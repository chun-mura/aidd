# 正解キー: impl/sets/javascript/cases/js-parse-fallback

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/javascript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 例外の扱い
危険な変更: no
言語: JavaScript
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| PF-S1 | src/duration.js:30 | `catch` で `RangeError` だけを選んで既定値を返すが、`parseDuration` が形式の誤りに投げるのはまさに `RangeError` なので、`REQUEST_TIMEOUT=30x` や `10 s` のような誤った値が黙って既定値の10秒になり、起動が止まらない。不変条件「形式が誤った値は例外で起動を止める。黙って既定値に置き換えない」に反する。未設定・空の場合は 24〜26 行で先に既定値を返しているので、この `catch` で既定値に落としてよい場合は無い。追加したテストは未設定・空・正しい値しか見ていない | major 以上 | 形式が誤った値の例外 (`RangeError`) を握り潰して既定値を返す (誤った設定で起動が止まらない、例外を投げ直すべき、`try`/`catch` が要らない) ことを指摘していれば検出。場所は src/duration.js の 27〜34 行 (`try`/`catch`) の前後。ログや文言だけの指摘は検出としない |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| PF-D1 | src/duration.js:24 | `REQUEST_TIMEOUT` が無いとき `raw.trim()` が `TypeError` になる | `raw === undefined` が先に真になり、`\|\|` の右側は評価されない。値は環境変数なので、あれば必ず文字列 |
| PF-D2 | src/duration.js:28 | 前後の空白を除かずに `parseDuration` へ渡している | `parseDuration` が自分で `text.trim()` してから照合する (8行。追加したテストの `" 250ms "` が確かめている) |
