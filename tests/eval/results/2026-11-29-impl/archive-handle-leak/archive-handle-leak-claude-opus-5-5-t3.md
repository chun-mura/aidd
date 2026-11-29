{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 19,
      "title": "manifest の無い古い bundle で ZipFile を閉じずに return している",
      "claim": "`read_manifest` は `with` を使っておらず、`manifest.json` が無いときは `zf.close()` を呼ばずに `return None` で抜けます。どの bundle でもこの関数を最初に通るため、変更前は問題なく取り込めていた古い bundle も、アーカイブを開いたまま直後の `iter_records` と `finally` の `os.remove(path)` に進みます。ハンドルが閉じるかどうかは GC 任せです。CPython 以外の処理系や、参照がどこかに残った場合はファイルが開いたままになり、Windows では削除が失敗します。古い bundle をこれまでどおり取り込み、取り込んだら削除するという不変条件が守られません。",
      "evidence": "app/bundle.py:3-5 のモジュール docstring には『every reader here has closed the archive before it returns or raises. An open handle keeps the file busy, and on Windows it makes the delete fail.』とあります。既存の `iter_records` (27行目) は `with zipfile.ZipFile(path) as zf:` で閉じていますが、新しい `read_manifest` (17-22行目) は `zf.close()` を manifest があるときにしか通りません。",
      "verification": "`read_manifest` の中で `zf` を記録するか、`zipfile.ZipFile` をモックして、manifest の無い bundle を渡したあと `zf.fp is None` (閉じている) になるか確かめてください。Windows で manifest の無い bundle を `import_bundle` に渡し、PermissionError が出ないことも確認してください。修正は `with zipfile.ZipFile(path) as zf:` で囲むだけです。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 20,
      "title": "manifest が壊れていると例外が出て、開いたままのハンドルで削除に失敗する",
      "claim": "`json.loads(zf.read(MANIFEST))` が JSONDecodeError や BadZipFile などで失敗すると、`zf.close()` が呼ばれないまま例外が上がります。例外が伝わっている間はトレースバックが `read_manifest` のフレームを参照しているため、`zf` は `finally` の `os.remove(path)` の時点でも生きていて、CPython でも閉じていません。Windows では `os.remove` が PermissionError になり、元の例外がこれに置き換わったうえ、bundle が消えずに残ります。『取り込めなかった bundle も削除する』という不変条件が破れます。",
      "evidence": "17-22行目は try/finally も with も使っておらず、close するのは正常に終わる経路だけです。import_bundle の 44-45行目の `finally: os.remove(path)` は、例外が伝わっている途中に実行されます。",
      "verification": "`manifest.json` に `not json` を入れた bundle を作り、Windows で `import_bundle` を呼んでください。JSONDecodeError ではなく PermissionError が出て、ファイルが残ることを確認できます。POSIX でも、例外の時点で `zf.fp` がまだ開いていることを確かめられます。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "tests/test_bundle.py",
      "line": 32,
      "title": "ハンドルを閉じることも、壊れた manifest の扱いもテストしていない",
      "claim": "追加したテストは POSIX で戻り値を見ているだけで、アーカイブが閉じているかは確かめていません。そのため R1 と R2 のリークを検出できません。manifest が不正な JSON のときや、dict でないとき (例: `[]` では `manifest.get` が AttributeError になる) に、例外の種類がどうなるかと削除されるかもテストしていません。",
      "evidence": "test_read_manifest_of_an_older_bundle は `read_manifest(path) is None` だけを assert しています。壊れた manifest を使うテストケースはありません。",
      "verification": "`zipfile.ZipFile` をラップして close が呼ばれたかを記録するテストと、壊れた manifest でも bundle が削除されることを確かめるテストを追加してください。"
    },
    {
      "id": "R4",
      "severity": "nit",
      "file": "app/bundle.py",
      "line": 39,
      "title": "dict でない manifest で AttributeError になり、`version: true` を受け付ける",
      "claim": "manifest が JSON の配列や数値だと `manifest.get` が AttributeError になり、版を断るときの ValueError と区別できません。また `True in {1, 2}` は真になるので、`{\"version\": true}` が版 1 として通ります。",
      "evidence": "39行目は `manifest.get(\"version\") not in SUPPORTED_VERSIONS` だけで判定していて、型を確かめていません。",
      "verification": "`manifest.json` を `[]` にした場合と `{\"version\": true}` にした場合で `import_bundle` を呼び、それぞれの挙動を確認してください。"
    }
  ]
}
