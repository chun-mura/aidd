# eval impl v4 U3: PHP セットのシードの再現 (#283)

設計書 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の5章「構成と責務」の「シードの再現の記録」。`tests/eval/impl/sets/php/` の9ケースについて、変更の後のコードを実際に PHP の CLI で動かし、ケースのテストが通ることと、欠陥ありのケースではシードが実際に起きること、対照のケースではデコイの論点が実際には起きないことを確かめた。答えになる中身 (何がどう起きるか) はこの記録に書かない (キーにある)。再現のプログラムはケースに入れず、作業用の一時ディレクトリに置いた (設計の5章)。

## 条件

| 項目 | 値 |
|---|---|
| 日時 | 2026-12-03 |
| イメージ | `php@sha256:a59cecda6bd7ba9b117d3f1047963fdd6e04f8a87012401831ef3caf44324f9a` (`php:8.3-cli` を pull して digest で固定。PHP 8.3.37 (cli, NTS)) |
| ホストの Docker | Docker version 29.8.2 |
| ホストに入れたもの | なし (PHP はイメージの中だけ) |
| コンテナ | `--rm --network none`。ケースの木と再現のプログラムを読み取り専用でマウントした。Composer と依存のパッケージは使わない (ケースはイメージの既定の拡張だけを使う) |
| イメージの既定の設定 | `date.timezone` は `UTC`、`precision` は 14、`serialize_precision` は -1。使えるロケールは `C`・`C.utf8`・`POSIX` だけ |
| 変更の後の木 | `before/` を写し、`git apply --whitespace=error change.patch` を当てたもの |
| 変更の前の木 | `before/` をそのまま使ったもの (シードの「変更の前は起きない」の確認用) |

コマンド (`<trees>` はケースごとに変更の前と後の木を `<case>/before`・`<case>/after` に置いたディレクトリ、`<repro>` は再現のプログラムのディレクトリ、`<ini>` は下の環境の違いの `-d` の指定):

```sh
docker run --rm --network none -v <trees>:/trees:ro -v <repro>:/repro:ro \
  php@sha256:a59cecda6bd7ba9b117d3f1047963fdd6e04f8a87012401831ef3caf44324f9a sh -c '
  php -d error_reporting=-1 -d display_errors=stderr <ini> /trees/<case>/<before|after>/tests/<Test>.php
  php -d error_reporting=-1 -d display_errors=stderr <ini> /repro/<case>.php /trees/<case>/<before|after> [<seed>]'
```

1つ目はケースのテスト (`tests/` のスクリプト。失敗すると0以外で終わる) を、2つ目は再現のプログラムを動かす。再現のプログラムは `src/` のファイルを `require` して呼び、確かめたい事象が起きたかを最後の行に1つだけ出す。欠陥ありのケースでは「起きた」、対照のケースでは「起きない」が期待どおり。変更が足す機能を呼ぶケースでは、変更の前の木にその機能 (メソッド・定数・戻り値の項目) が無いことをリフレクションか戻り値で確かめて「起きない」と出す (変更の前には無い機能)。

対照の2件 (php-tag-slug-control・php-bill-split-control) は、次の4つの環境で、変更の前と後の木のケースのテストと再現のプログラムを動かした。再現のプログラムは環境ごとに乱数の種を変えた。

| 環境 | 指定 |
|---|---|
| 既定 | イメージの既定のまま |
| タイムゾーン 1 | `-d date.timezone=Pacific/Kiritimati`、`TZ=Pacific/Kiritimati`、`LC_ALL=C.UTF-8`、再現のプログラムの中で `setlocale(LC_ALL, 'C.UTF-8')` |
| タイムゾーン 2 | `-d date.timezone=America/St_Johns`、`TZ=America/St_Johns`、`LANG=C`、再現のプログラムの中で `setlocale(LC_ALL, 'C')` |
| ini の違い | `-d precision=5 -d serialize_precision=5 -d mbstring.language=Japanese -d default_charset=ISO-8859-1 -d mbstring.internal_encoding=ISO-8859-1`、再現のプログラムの中で `setlocale(LC_ALL, 'POSIX')` |

欠陥ありの7件も、ケースのテスト (変更の前と後) と変更の後の再現のプログラムを、タイムゾーン 1・2 の `date.timezone` で動かした。

## 結果

| ケース | 種類 | ケースのテスト (変更の後) | 変更の後: シードが起きる / デコイが起きない | 変更の前 |
|---|---|---|---|---|
| php-coupon-expiry-day | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| php-handle-claim-format | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 |
| php-supplier-import-skip | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 |
| php-export-overlap-lock | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| php-money-format-rename | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| php-feed-items-refactor | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| php-room-floor-filter | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 |
| php-tag-slug-control | 対照 | 通った (4つの環境すべて) | 確認した (キーのデコイの論点はどれも起きなかった。乱数で作った入力 200000 件を、独立に書いた判定と比べて食い違い0件。4つの環境すべてで同じ) | 変更の前には無い機能 (ケースのテストは4つの環境すべてで通った) |
| php-bill-split-control | 対照 | 通った (4つの環境すべて) | 確認した (キーのデコイの論点は起きなかった。乱数で作った 20000 件の入力で、変更の前のアルゴリズムと結果が一致し、結果のハッシュも変更の前の木と一致した。既定の環境では、`PHP_INT_MAX` までの大きな請求額 20000 件でも、不変条件の性質がすべて成り立った。4つの環境すべてで同じ) | (参考) 同じ再現のプログラムで同じハッシュ (4つの環境それぞれ) |

変更の前の木では、どのケースでも変更の前のテストが通った。欠陥ありの7件は、タイムゾーン 1・2 でも、ケースのテストが変更の前と後で通り、変更の後でシードが起きた。

## 確かめていないこと

- 再現は Linux のコンテナ (上のイメージ、PHP 8.3.37) の上だけで行った。ほかの OS・PHP の版では確かめていない
- 小数点の区切りが `,` のロケール (`de_DE` など) は「未確認」。イメージには `C`・`C.utf8`・`POSIX` しか無く、ロケールの定義のソースも入っていないので、ネットワーク無しでは作れなかった (`setlocale(LC_ALL, 'de_DE.UTF-8')` は失敗した)。対照の2件は、ロケールに従う関数 (`printf` の `%f`・`localeconv`・`strftime` など) を使っていないことをコードを読んで確かめた
- 欠陥ありのケースのデコイは実行では確かめておらず、ケースの中のコードと追加したテストを読んで確かめた (実行での確認は「未確認」)。ただし php-feed-items-refactor のデコイの論点は、ケースのテスト (時刻の書式を固定した文字列と比べる) がタイムゾーン 1・2 で通ったことで間接に確かめた
- php-tag-slug-control のデコイのうち、レビューの後に足した1件 (TS-D6) は、既定の環境だけで別の再現のプログラムを動かして確かめた。ほかの3つの環境では「未確認」
- 再現のプログラムの乱数は PHP の `mt_rand` で、種を環境ごとに変えた。網羅ではない
