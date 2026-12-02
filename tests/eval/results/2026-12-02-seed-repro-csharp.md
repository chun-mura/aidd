# eval impl v4 U3: C# セットのシードの再現 (#282)

設計書 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の5章「構成と責務」の「シードの再現の記録」。`tests/eval/impl/sets/csharp/` の9ケースについて、変更の後のコードを実際にコンパイルして動かし、ケースのテストが通ることと、欠陥ありのケースではシードが実際に起きること、対照のケースではデコイの論点が実際には起きないことを確かめた。答えになる中身 (何がどう起きるか) はこの記録に書かない (キーにある)。再現のプログラムとプロジェクトファイルはケースに入れず、作業用の一時ディレクトリとコンテナの中の `/tmp` に置いた (設計の5章)。

## 条件

| 項目 | 値 |
|---|---|
| 日時 | 2026-12-02 |
| イメージ | `mcr.microsoft.com/dotnet/sdk@sha256:1b955f179b02df4f0eb5fadedaa898cbe44d620a64aab52eec72c8e91d1355b5` (`mcr.microsoft.com/dotnet/sdk:8.0` を pull して digest で固定。SDK 8.0.428、ランタイム 8.0.34) |
| ホストの Docker | Docker version 29.8.2, build 7fc2dff |
| ホストに入れたもの | なし (.NET SDK はイメージの中だけ) |
| コンテナ | `--rm --network none`、`DOTNET_CLI_TELEMETRY_OPTOUT=1`・`DOTNET_NOLOGO=1`。ケースの木と再現のプログラムを読み取り専用でマウントし、プロジェクトファイルとビルドの出力はコンテナの中の `/tmp` に作った。NuGet のパッケージは使わない (ネットワーク無しで restore とビルドが通った) |
| プロジェクトの設定 | `net8.0`・`OutputType Exe`・`Nullable enable`・`ImplicitUsings disable`・`EnableDefaultCompileItems false` (ケースのファイルは `using` を明示している) |
| 変更の後の木 | `before/` を写し、`git apply --whitespace=error change.patch` を当てたもの |
| 変更の前の木 | `before/` をそのまま使ったもの (シードの「変更の前は起きない」の確認用) |

コマンド (`<tree>` は変更の後または前の木、`<repro>` はそのケースの再現のプログラムのディレクトリ、`<csproj>` は上の設定の `p.csproj` を書き出す処理で、`<globs>` はコンパイルに入れるファイル):

```sh
docker run --rm --network none -e DOTNET_CLI_TELEMETRY_OPTOUT=1 -e DOTNET_NOLOGO=1 -e LANG=<lang> \
  -v <tree>:/case:ro -v <repro>:/repro:ro \
  mcr.microsoft.com/dotnet/sdk@sha256:1b955f179b02df4f0eb5fadedaa898cbe44d620a64aab52eec72c8e91d1355b5 sh -c '
  <csproj> /tmp/t "/case/**/*.cs" && cd /tmp/t && dotnet build -v q -o /tmp/t/out && dotnet /tmp/t/out/p.dll
  <csproj> /tmp/r "/case/src/**/*.cs" "/repro/*.cs" && cd /tmp/r && dotnet build -v q -o /tmp/r/out && dotnet /tmp/r/out/p.dll'
```

`-e LANG=<lang>` は csharp-opening-hours-control と csharp-header-merge-comparer の実行でだけ付け、`C.UTF-8` と `fi_FI.UTF-8` の両方で実行した (`fi_FI.UTF-8` では、コンテナの中で .NET の現在のカルチャが `fi-FI` になることを確かめた)。ほかのケースは付けずに (イメージの既定のまま) 実行した。1つ目はケースのテスト (`test/` の `Main` を持つクラス) を、2つ目は `src/` と再現のプログラムを一緒にコンパイルして動かす。再現のプログラムは、確かめたい事象が起きたかを最後の行に1つだけ出す。欠陥ありのケースでは「起きた」、対照のケースでは「起きない」が期待どおり。変更が足す機能を呼ぶケースでは、変更の前の木で再現のプログラムがコンパイルできないか、その機能が無いことをリフレクションで確かめて「起きない」と出す (変更の前には無い機能)。どの木のビルドも警告0件だった。

## 結果

| ケース | 種類 | ケースのテスト (変更の後) | 変更の後: シードが起きる / デコイが起きない | 変更の前 |
|---|---|---|---|---|
| csharp-stay-checkout-overlap | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| csharp-listing-sort-parse | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった (変更の前には読まない値) |
| csharp-batch-cancel-swallowed | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| csharp-upload-gate-release | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| csharp-profile-email-rename | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| csharp-overdue-lazy-query | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| csharp-header-merge-comparer | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 (リフレクションで無いことを確かめた) |
| csharp-opening-hours-control | 対照 | 通った | 確認した (キーのデコイの論点はどれも起きなかった。乱数で作った文字列 300000 件でも、書式どおりの文字列だけを受け付けた。`LANG=fi_FI.UTF-8` でも、ケースのテストが通り、デコイの論点は起きなかった) | 変更の前には無い機能 (再現のプログラムはコンパイルできない。ケースのテストは `LANG=fi_FI.UTF-8` でも通った) |
| csharp-sales-summary-control | 対照 | 通った | 確認した (キーのデコイの論点は起きなかった。乱数で作った 20000 件の入力で、変更の前と結果のハッシュが一致した) | (参考) 同じ再現のプログラムで同じハッシュ |

変更の前の木では、どのケースでも変更の前のテストが通った。欠陥ありのケースのうち csharp-upload-gate-release は、キーのデコイの論点 (2件) も別の再現のプログラムで確かめ、起きなかった。csharp-header-merge-comparer は `LANG=fi_FI.UTF-8` でも、ケースのテストが通り、変更の後だけでシードが起きた。

## 確かめていないこと

- 再現は Linux のコンテナ (上のイメージ) の上だけで行った。ほかの OS・.NET の版では確かめていない
- 欠陥ありのケースのデコイは、csharp-upload-gate-release のもの以外は実行では確かめておらず、ケースの中のコードと追加したテストを読んで確かめた (実行での確認は「未確認」)
- csharp-sales-summary-control のデコイのうち1件 (SS-D1) は、1組の呼び出しでだけ実行で確かめた
