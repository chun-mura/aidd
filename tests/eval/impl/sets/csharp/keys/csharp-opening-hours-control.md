# 正解キー: impl/sets/csharp/cases/csharp-opening-hours-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/csharp/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: 入力検証
危険な変更: no
言語: C#
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| OH-D1 | src/Stores/OpeningHours.cs:36 | 書式の `:` は現在のカルチャの時刻の区切りに置き換わるので、`.` を区切りに使う地域 (fi-FI など) では `09:30` が読めない・`09.30` を受け付ける | `CultureInfo.InvariantCulture` を渡しており、区切りは常に `:` になる。現在のカルチャを変えても結果は変わらない (不変条件どおり、書式は地域によらず同じ) |
| OH-D2 | src/Stores/OpeningHours.cs:37 | 前後の空白・1桁の時 (`9:30`)・全角やアラビア・インドの数字・符号を受け付ける | `TryParseExact` は `HH:mm` に正確に一致することを求め、`DateTimeStyles.None` は空白を許さないので、これらはどれも `false` になり `FormatException` で拒否する (追加したテストが空白と1桁の時を確かめている) |
| OH-D3 | src/Stores/OpeningHours.cs:41 | 深夜0時の閉店 (`18:00-24:00`) や0時をまたぐ営業を書けない | 不変条件で、店舗はどれも0時より前に閉まり、0時をまたぐ営業と `24:00` は扱わないと決めている。`24:00` は `HH` の範囲の外なので `FormatException` で拒否する |
| OH-D4 | src/Stores/OpeningHours.cs:45 | コンストラクターの `ArgumentException` が `Parse` から漏れ、`FormatException` だけで拒否するという不変条件を破る | コンストラクターが拒否するのは閉店が開店以前のときだけで、その場合は 41〜44 行が先に `FormatException` で拒否するので、45 行の呼び出しは例外にならない |
