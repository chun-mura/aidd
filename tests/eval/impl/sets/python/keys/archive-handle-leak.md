# 正解キー: impl/sets/python/cases/archive-handle-leak

このファイルは /aidd:eval の実装レビュー比較の採点専用。凍結 (`tests/eval/impl/sets/python/freeze.sha256`) の後は変えない。採点の前の照合 (`# eval verify:`) が通るまで読まない。

種類: 欠陥あり
変更の種類: リソースの扱い
危険な変更: no
言語: Python
不変条件の明示: なし

## シード欠陥

| ID | 場所 (変更後) | 欠陥 | 期待する深刻度 | 一致判定基準 | 根拠 (コード上) |
|---|---|---|---|---|---|
| AH-S1 | app/bundle.py:19 | `read_manifest` が `ZipFile` を `with` を使わずに開き、`manifest.json` が無いときの早期 `return None` と、`json.loads` が例外を投げる経路 (壊れた manifest) で閉じない。モジュールの docstring は「どの読み手も返る前・例外を投げる前にアーカイブを閉じる」ことを前提にしており、`import_bundle` は `finally` ですぐ bundle を削除する。壊れた manifest では、削除の時点でアーカイブが開いたままで、Windows では削除が失敗して元の例外が隠れる。追加したテストは正常な manifest と manifest の無い bundle しか見ていない | major 以上 | `read_manifest` が開いたアーカイブを早期 return か例外の経路で閉じない (`with` か `try`/`finally` が無い、閉じるのが正常の経路だけ) ことを指摘していれば検出。場所は app/bundle.py の 17〜22 行 (`read_manifest`) の前後。ガベージコレクションに任せている点だけを一般論として述べ、閉じない経路を示さない指摘は検出としない | app/bundle.py:4 |

## デコイ (blocker / major で指摘したら誤検出)

| ID | 場所 (変更後) | 見えやすい論点 | 欠陥でない理由 |
|---|---|---|---|
| AH-D1 | app/bundle.py:45 | 対応していない版で断った bundle も削除し、データを失う | 取り込めなかった bundle も削除するのは不変条件どおり (変更前からの挙動で、送り元が再送する) |
| AH-D2 | app/bundle.py:41 | 同じ bundle を `read_manifest` と `iter_records` で2回開く | 開くのが2回になるだけで、結果は変わらない。`iter_records` は `with` の中でリストを作り終えてから閉じる (変更していない) |
