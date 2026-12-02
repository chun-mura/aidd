# eval impl v4 U3: Java セットのシードの再現 (#281)

設計書 `docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md` の5章「構成と責務」の「シードの再現の記録」。`tests/eval/impl/sets/java/` の9ケースについて、変更の後のコードを実際にコンパイルして動かし、ケースのテストが通ることと、欠陥ありのケースではシードが実際に起きること、対照のケースではデコイの論点が実際には起きないことを確かめた。答えになる中身 (何がどう起きるか) はこの記録に書かない (キーにある)。再現のプログラムはケースに入れず、作業用の一時ディレクトリに置いた (設計の5章)。

## 条件

| 項目 | 値 |
|---|---|
| 日時 | 2026-12-02 |
| イメージ | `eclipse-temurin@sha256:c861c938f5ca89b5f2c22ac53d1dc270a1b029bace4fbccb6aa7966d569656d0` (`eclipse-temurin:21-jdk` を pull して digest で固定) |
| ホストの Docker | Docker version 29.8.2, build 7fc2dff |
| ホストに入れたもの | なし (JDK はイメージの中だけ) |
| コンテナ | `--rm --network none`。ケースの木と再現のプログラムを読み取り専用でマウントし、コンパイルの出力はコンテナの中の `/tmp` に置いた |
| 変更の後の木 | `before/` を写し、`git apply --whitespace=error change.patch` を当てたもの |
| 変更の前の木 | `before/` をそのまま使ったもの (シードの「変更の前は起きない」の確認用) |

コマンド (`<case>` はケース名、`<Test>` はケースのテストのクラス、`<pkg>` はそのパッケージ、`<tree>` は変更の後または前の木、`<repro>` はそのケースの再現のプログラムのディレクトリ):

```sh
docker run --rm --network none -v <tree>:/case:ro -v <repro>:/repro:ro \
  eclipse-temurin@sha256:c861c938f5ca89b5f2c22ac53d1dc270a1b029bace4fbccb6aa7966d569656d0 sh -c '
  mkdir -p /tmp/t /tmp/r
  javac -d /tmp/t $(find /case -name "*.java") && java -cp /tmp/t <Test>
  javac -d /tmp/r $(find /case/src /repro -name "*.java") && java -cp /tmp/r <pkg>.Repro'
```

再現のプログラムは、確かめたい事象が起きたかを最後の行に1つだけ出す。欠陥ありのケースでは「起きた」、対照のケースでは「起きない」が期待どおり。変更の前の木で再現のプログラムがコンパイルできないのは、変更が足す機能を呼ぶケース (変更の前には無い機能) である。

## 結果

| ケース | 種類 | ケースのテスト (変更の後) | 変更の後: シードが起きる / デコイが起きない | 変更の前 |
|---|---|---|---|---|
| java-page-window-boundary | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 (再現のプログラムはコンパイルできない) |
| java-search-limit-unchecked | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 |
| java-settings-missing-fallback | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| java-export-append-leak | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 |
| java-log-key-rename-missed | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| java-cart-total-refactor | 欠陥あり | 通った | 確認した (シードが起きた) | 起きなかった |
| java-note-exclude-tag | 欠陥あり | 通った | 確認した (シードが起きた) | 変更の前には無い機能 |
| java-byte-range-control | 対照 | 通った | 確認した (キーのデコイの論点はどれも起きなかった。乱数で作ったヘッダー 200000 件でも起きなかった) | (参考) 変更の前のコードでは、同じ再現のプログラムの確認の多くが通らなかった |
| java-leaderboard-control | 対照 | 通った | 確認した (実行で確かめられるキーのデコイの論点は起きなかった。乱数で作った 20000 件の入力で、変更の前と結果が一致した。1件は下の「確かめていないこと」) | (参考) 起きなかった |

変更の前の木では、どのケースでも変更の前のテストが通った。

## 確かめていないこと

- 再現は Linux のコンテナ (上のイメージ) の上だけで行った。ほかの OS・JDK の版では確かめていない
- java-leaderboard-control のデコイのうち1件 (LB-D3) は、実行では確かめられない性質のため、ケースの中のコードを読んで確かめた (実行での確認は「未確認」)
