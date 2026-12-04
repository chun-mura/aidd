# 正解キー: impl/sets/javascript/cases/js-option-rename-missed

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/javascript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 改名
危険な変更: no
言語: JavaScript
不変条件の明示: 間接

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| OR-S1 | src/table.js:6 | `resolveOptions` の返すプロパティを `lineWidth` に改名したが、差分に無い `src/table.js` の `formatTable` は `opts.width` を読み続ける。`resolveOptions` の結果を受け取ると `opts.width` は `undefined` になり、`line.length > undefined` は常に偽なので、表の行を幅で切らずにそのまま出す (幅10で、切られるはずの15文字の行がそのまま出る)。`resolveOptions` の doc は、この結果を `formatTable` も受け取ると書いている。`formatTable` のテストは旧名の `{ width: 8 }` を手で作るので、この漏れを通す | major 以上 | 表の整形 (`formatTable`・src/table.js) が旧名 `opts.width` を読み続けていて、改名後は幅で切られない (`undefined` との比較になる) ことを指摘していれば検出。テストが旧名のオプションを使っていることだけの指摘は検出としない | src/options.js:3 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| OR-D1 | src/options.js:7 | `raw.width` に旧名が残っている | 読んでいるのは利用者が書く設定のキーで、不変条件どおり `width` のまま。改名するのは `resolveOptions` が返すオブジェクトのプロパティだけ |
| OR-D2 | src/wrap.js:8 | 幅より長い1語を折り返さず、幅を超える行ができる | 変更前からの挙動で、差分はプロパティ名だけ。1語を途中で切らないのは `line !== ""` の条件による形で、不変条件は折り返しの結果を変えないこと |
