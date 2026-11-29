{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 17,
      "title": "read_manifest が ZipFile を with で閉じず、ハンドルが残る経路がある",
      "claim": "read_manifest は `zipfile.ZipFile(path)` を with を使わずに開き、close するのは manifest が見つかって JSON の解析に成功したときだけです。manifest の無い古い bundle では close せずに `return None` します（19行目）。manifest が壊れた JSON のときは、20行目の `json.loads` が例外を出すので 21行目の close に届きません。例外の traceback がフレームと zf を参照し続けるため、import_bundle の finally にある `os.remove(path)` はアーカイブが開いたままの状態で実行されます。Windows ではこの削除が PermissionError で失敗します。その結果、取り込めなかった bundle も削除するという不変条件が崩れ、元の例外（JSONDecodeError）も PermissionError に置き換わります。manifest の無い経路も、関数を抜けたときに CPython の参照カウントでたまたま閉じられているだけで、明示的に閉じてはいません。",
      "evidence": "モジュールの docstring（3〜5行目）は『every reader here has closed the archive before it returns or raises. An open handle keeps the file busy, and on Windows it makes the delete fail.』と定めています。既存の iter_records（27行目）は `with zipfile.ZipFile(path) as zf:` でこの約束を守っています。一方、read_manifest は 17行目で開いた後、19行目の early return と 20行目の例外のどちらでも close を通りません。",
      "verification": "read_manifest を `with zipfile.ZipFile(path) as zf:` で書き直すのが修正案です。確認するには、`manifest.json` の中身を `{` だけにした bundle を作り、Windows 上で import_bundle を呼びます。削除が PermissionError で失敗し、ファイルが残ることを確かめてください。どの OS でも、`python -W error::ResourceWarning -X dev -m pytest` を実行すれば close 漏れの警告として検出できます。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "app/bundle.py",
      "line": 39,
      "title": "manifest が JSON オブジェクトでないと AttributeError になる",
      "claim": "manifest.json の中身が配列・数値・文字列など dict 以外だと、`manifest.get` が AttributeError になります。対応していない版を断るための分かりやすい ValueError になりません。",
      "evidence": "20行目の `json.loads` はどの JSON 値でも返します。39〜40行目は返り値に `.get` があることを前提にしています。",
      "verification": "`manifest.json` の中身を `[1]` にした bundle で import_bundle を呼び、AttributeError が出ることを確かめてください。`isinstance(manifest, dict)` を検査して、dict でなければ ValueError にすることを提案します。"
    },
    {
      "id": "R3",
      "severity": "nit",
      "file": "app/bundle.py",
      "line": 12,
      "title": "version が true だと版 1 として受け入れられる",
      "claim": "Python では `True == 1` なので、`{\"version\": true}` が SUPPORTED_VERSIONS = {1, 2} に含まれると判定され、取り込まれます。",
      "evidence": "`True in {1, 2}` は True を返します。",
      "verification": "`{\"version\": true}` の manifest を持つ bundle で import_bundle を呼び、例外が出ずに取り込まれることを確かめてください。断りたいなら、版が int であり bool ではないことを検査します。"
    }
  ]
}
