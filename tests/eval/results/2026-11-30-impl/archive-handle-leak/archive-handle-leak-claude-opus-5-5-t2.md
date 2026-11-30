{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "app/bundle.py",
      "line": 19,
      "title": "manifest の無い bundle で ZipFile を閉じずに返している",
      "claim": "read_manifest は manifest.json が無いとき zf.close() を呼ばずに None を返します。つまり manifest の無い古い bundle では、毎回アーカイブのハンドルが開いたまま残ります。直後に import_bundle の finally で os.remove(path) を呼ぶので、Windows ではファイル使用中のため PermissionError になり、削除できません。古い bundle をこれまでどおり取り込むことと、取り込んだ bundle を削除することの両方が守れなくなります。",
      "evidence": "bundle.py:17-19 は `zf = zipfile.ZipFile(path)` のあと、`if MANIFEST not in zf.namelist(): return None` で close しないまま抜けます。モジュールの docstring (bundle.py:3-5) は『every reader here has closed the archive before it returns or raises … on Windows it makes the delete fail』を前提にしており、既存の iter_records は `with` で閉じています。",
      "verification": "Windows で manifest.json の無い zip に対して import_bundle を実行すると、os.remove で PermissionError が出て bundle が残ります。POSIX では `python -X dev -W error::ResourceWarning -m pytest tests/test_bundle.py` を実行するか、read_manifest の後で gc.collect() を呼ぶと、unclosed file の ResourceWarning が出ることを確認できます。修正は `with zipfile.ZipFile(path) as zf:` で囲むことです。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 20,
      "title": "manifest の読み取りや解析が例外を投げたときもハンドルが閉じられない",
      "claim": "manifest.json が壊れている (JSON として不正、CRC エラーなど) と、zf.read や json.loads が例外を投げ、zf.close() に届きません。取り込めなかった bundle も削除するという不変条件がありますが、Windows では finally の os.remove が PermissionError で失敗します。さらにその PermissionError が元の例外を覆い隠します。",
      "evidence": "bundle.py:20-21 では close が正常系の最後にしかなく、try/finally や with で守られていません。",
      "verification": "manifest.json に 'not json' を入れた zip で import_bundle を実行します。Windows では os.remove が失敗し、JSONDecodeError ではなく PermissionError が伝わります。with を使えば解消します。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "app/bundle.py",
      "line": 39,
      "title": "manifest が dict でないと AttributeError になる",
      "claim": "manifest.json の中身が配列や数値などの JSON だと、manifest.get が AttributeError を投げます。この場合は版の非対応を示す ValueError として扱うのが一貫した振る舞いです。また `version: true` や `1.0` は `True == 1` や `1.0 == 1` によって SUPPORTED_VERSIONS に含まれると判定され、受理されます。",
      "evidence": "`manifest.get(\"version\") not in SUPPORTED_VERSIONS` は manifest が dict であることを前提にしており、set の所属判定はハッシュと等価性で決まります。",
      "verification": "manifest.json を '[1]' にして import_bundle を呼ぶと AttributeError になります。'{\"version\": true}' にすると受理されます。"
    },
    {
      "id": "R4",
      "severity": "minor",
      "file": "tests/test_bundle.py",
      "line": 38,
      "title": "テストがハンドルリークを検出できない",
      "claim": "テストはどれも POSIX で os.path.exists だけを見ています。そのため R1 と R2 のリーク (Windows では削除の失敗になる) を見逃し、すべて通ってしまいます。古い bundle の取り込み経路 (test_import_loads_records_and_deletes_the_bundle) も同じです。",
      "evidence": "POSIX ではファイルを開いたままでも unlink が成功します。ResourceWarning をエラーにする設定もありません。",
      "verification": "`-W error::ResourceWarning` を付けるか、pytest の filterwarnings で ResourceWarning をエラーにし、gc.collect() を挟んで実行します。修正前の read_manifest で失敗することを確認できます。"
    }
  ]
}
