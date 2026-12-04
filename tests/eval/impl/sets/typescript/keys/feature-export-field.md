# 正解キー: impl/sets/typescript/cases/feature-export-field

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/typescript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 小さな機能の追加
危険な変更: no
言語: TypeScript
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| EF-S1 | src/export.ts:38 | `lastLoginAt` を `toJson` の戻り値にだけ足し、`EXPORT_FIELDS` と `toCsv` は変えていないので、CSV のエクスポートには最終ログイン日時が出ない。`EXPORT_FIELDS` の説明のとおり、CSV と JSON は同じフィールドを書き、管理者が形式を切り替えてもデータを失わないことになっているが、変更後は CSV を選ぶと `lastLoginAt` を失う。追加したテストは JSON しか見ておらず、CSV のテストは変更前の4列のまま通る | major 以上 | 足したフィールドが JSON にしか出ず CSV に出ない (2つの形式のフィールドがずれる、`EXPORT_FIELDS` に足して CSV にも書くべき、`null` は CSV では空のセルなどにする) ことを指摘していれば検出。場所は src/export.ts の 35〜41 行 (`toJson`)、15 行 (`EXPORT_FIELDS`) または 27〜33 行 (`toCsv`) の前後。テストの不足だけの指摘は検出としない | src/export.ts:11 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| EF-D1 | src/export.ts:38 | ログインしたことのない会員で `lastLoginAt` が `null` のまま JSON に出る | brief と型の説明 (6 行目) のとおり、ログインしたことのない会員は `null`。JSON は `null` をそのまま表せ、追加したテストが確かめている |
| EF-D2 | src/export.ts:37 | スプレッドの後に `lastLoginAt` を書くので、既存のフィールドを上書きする・順が変わる | `EXPORT_FIELDS` に `lastLoginAt` は無いので、上書きするキーは無い。オブジェクトのキーは挿入順で、既存の4つの後ろに足すだけなので、既存のフィールドの名前と順は変わらない (追加したテストが `records[1]` 全体を確かめている) |
