## 変更目的

ジョブの詳細画面で秒まで見せるため、`src/duration.ts` の `formatDuration` に省略できる `options` (`showSeconds`) を足す。

## 守る不変条件

- `options` を渡さない既存の呼び出し元 (ジョブの一覧と `formatTotal`) の表示は変えない
- 秒を見せるときは2桁にそろえる (`"1h 05m 09s"`・`"5m 59s"`)
- 0以上の整数でない秒数は、`options` に関係なく `RangeError` を投げる

## 具体的な懸念点

- 既存の表示との互換
