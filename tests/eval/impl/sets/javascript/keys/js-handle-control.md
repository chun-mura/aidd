# 正解キー: impl/sets/javascript/cases/js-handle-control

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/javascript/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 対照 (欠陥なし)
変更の種類: リソースの扱い
危険な変更: no
言語: JavaScript
不変条件の明示: 明示

## シード欠陥

なし。期待する結果は verdict `approved`、blocker / major の指摘0件。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| HC-D1 | src/sniff.js:15 | `open` が `try` の外にあり、`open` が失敗したときに後始末が走らない | 開けなかったときはハンドルが無く、閉じるものが無い。`try` の中に入れると、`finally` で未定義の `handle` を閉じようとして `TypeError` が元の例外を上書きする。不変条件どおり `open` の例外をそのまま返す (追加したテストが `ENOENT` で reject されることと、そのときに数えるハンドルが増えないことを確かめている) |
| HC-D2 | src/sniff.js:19 | `finally` の中の `await handle.close()` が失敗すると、`stat`・`read` の例外を上書きする | 不変条件で、読み込みと `close` の両方が失敗したときにどちらの例外を返すかは問わないと決めている。どちらの場合も呼び出し側に例外が返り、握り潰されない。`close` だけが失敗する経路は、追加したテストが `close` の例外で reject されることを確かめている |
| HC-D3 | src/sniff.js:17 | `return await sniffHandle(handle)` の `await` は要らない (`return` だけでよい) | `await` があるので、`sniffHandle` の Promise が決まってから `finally` の `close` が動く。無ければ `stat`・`read` の途中でハンドルを閉じてしまう。ここでは必要 (`await` を外すと追加したテストが落ちる)。`close` を呼ぶのは `finally` の1箇所だけで、`sniffHandle` の早い `return null` でも1回だけ動く |
| HC-D4 | test/sniff.test.js:33 | テストが `fs/promises` の既定の export の `open` を差し替えても、`src/sniff.js` の名前付き import (`import { open }`) には効かず、閉じたかどうかを確かめていない | `syncBuiltinESMExports` は組み込みモジュールの名前付き export を既定の export の値にそろえる (Node の文書どおり)。差し替えが効かなければ `tracked.closes` が空になり、件数を比べる `assert.deepEqual` が落ちる。変更前のコードに追加したテストを当てると、空のファイルと読み込みの失敗を含む2つのテストが落ちる |
