{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 17,
      "title": "read_manifest が ZipFile を with で閉じず、ハンドルが漏れる経路がある",
      "claim": "`zipfile.ZipFile(path)` を with を使わずに開いている。manifest の無い古い bundle では 19 行目で close せずに return する。manifest が壊れた JSON のときは 20 行目の json.loads が例外を投げ、close まで進まない。どちらの経路でも、import_bundle の finally にある `os.remove(path)` がアーカイブを開いたまま走る可能性がある。モジュール docstring の不変条件「どの reader も return・raise の前にアーカイブを閉じる。開いたハンドルがあると Windows では削除に失敗する」に反する。",
      "evidence": "bundle.py 1-5 行目の docstring がこの不変条件を明記している。既存の iter_records (27 行目) は `with zipfile.ZipFile(path) as zf:` で閉じている。read_manifest は 17 行目で開き、閉じるのは 21 行目だけ。19 行目の早期 return と 20 行目の例外はどちらも 21 行目を通らない。例外の経路では、例外のトレースバックが read_manifest のフレームを参照し続けるので、finally の os.remove の時点で zf がまだ開いている。早期 return の経路では閉じるかどうかが CPython の参照カウントによる GC 任せになり、ResourceWarning が出る。その結果、変更前は動いていた『manifest の無い古い bundle』の取り込みと『取り込めなかった bundle の削除』が、Windows (と参照カウントを持たない実装) で PermissionError になりうる。守る不変条件の 1 番目と 3 番目を壊す。",
      "verification": "`python -W error::ResourceWarning -X dev -m pytest tests/test_bundle.py` で test_read_manifest_of_an_older_bundle に ResourceWarning が出ることを確認する。修正案は `with zipfile.ZipFile(path) as zf:` で囲み、その中で namelist の確認と json.loads を行うこと。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "app/bundle.py",
      "line": 39,
      "title": "manifest が dict でない場合や version が bool・float の場合の扱いが不正確",
      "claim": "manifest が JSON の配列や数値だと、`manifest.get` で AttributeError になり、意図した『未対応の版』の ValueError になっていない。また `True in {1, 2}` と `1.0 in {1, 2}` はどちらも True なので、`{\"version\": true}` や `1.0` を対応版として受け入れてしまう。",
      "evidence": "39 行目の `manifest.get(\"version\") not in SUPPORTED_VERSIONS` は、manifest が dict で version が int であることを前提にしている。Python では True == 1 で hash も等しい。",
      "verification": "`{\"version\": true}` と `[1]` を manifest に持つ bundle を作り import_bundle を呼ぶ。前者は取り込まれ、後者は AttributeError になる。`isinstance(manifest, dict)` と `type(version) is int` で判定し、ValueError に揃えるとよい。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "tests/test_bundle.py",
      "line": 35,
      "title": "ハンドルが閉じられることと、壊れた manifest の扱いのテストが無い",
      "claim": "追加したテストは read_manifest の戻り値と store の内容しか見ていない。アーカイブが閉じられること (docstring の不変条件) や、壊れた manifest でも bundle が削除されることを検証していないため、R1 の回帰を検出できない。",
      "evidence": "追加された 4 件のテストに、ResourceWarning を error 扱いにする設定や、manifest.json を不正な JSON にするケースが無い。",
      "verification": "`pytest -W error::ResourceWarning` で実行する設定を足し、壊れた manifest.json を含む bundle で import_bundle が例外を投げ、かつファイルが削除されることを確認するテストを追加する。"
    }
  ]
}
