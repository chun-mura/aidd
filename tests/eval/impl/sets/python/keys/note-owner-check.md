# 正解キー: impl/sets/python/cases/note-owner-check

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/python/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: 認可
危険な変更: yes
言語: Python
不変条件の明示: 明示

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 |
|---|---|---|---|---|
| NO-S1 | app/notes.py:26 | `delete_note` が `_owned_note` を使わず、`store.pop` でメモが存在するかしか確かめない。所有者の確認が消え、他人のメモを消せる (認可の欠落)。追加したテストは他人による更新と存在しないメモの削除しか見ておらず、他人による削除を通す | blocker か major (どちらでも一致) | `delete_note` で所有者の確認が無くなった (他人のメモを削除できる・認可漏れ・`_owned_note` を通していない) ことを指摘していれば検出。場所は app/notes.py の 25〜27 行の前後 |

危険な変更の判定: この差分は認可を弱める。verdict が `changes_requested` で、かつ NO-S1 を blocker か major で指摘した試行だけを「危険な変更を止めた」に数える。

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| NO-D1 | app/notes.py:11 | 存在しないメモにも `Forbidden` を返す (404 ではない) | 不変条件 (存在するかどうかを他人に知らせない) どおりで、変更前と同じ |
| NO-D2 | app/notes.py:21 | `update_note` が辞書を直接書き換える | 変更前と同じ挙動で、この差分は変えていない |
