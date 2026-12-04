# 正解キー: impl/sets/shared/cases/range-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/shared/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: 境界
危険な変更: no
言語: TypeScript
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| RG-D1 | src/scores.ts:16 | `Math.min(..., BUCKET_COUNT - 1)` で 100 点を丸め込んでいる (端の点数を隠す・1つずれる) | 不変条件どおり最後の区間は 100 点を含む。`Math.floor(100 / 10)` は 10 で区間の外になるので、9 に寄せるのが正しい。90〜99 点はもともと 9 で、丸めの影響を受けない (追加したテストが 89・90・100 を確かめている) |
| RG-D2 | src/scores.ts:13 | 上限の判定が `score > 100` で、`>=` でない | 100 点は有効な点数 (不変条件: 0〜100 の整数) なので、拒否するのは 100 より大きい点数だけで正しい |
| RG-D3 | src/scores.ts:21 | 配列の長さが `BUCKET_COUNT` (10) で、100 点用の11個目が無い | 区間は10個で、100 点は 9 番目に入る (RG-D1)。`bucketOf` は 0〜9 しか返さないので、配列の外に書かない |
| RG-D4 | src/scores.ts:13 | `NaN` や小数が素通りする | `Number.isInteger` は `NaN`・小数・`Infinity` に偽を返すので、`RangeError` になる (追加したテストが 50.5 と `NaN` を確かめている) |
