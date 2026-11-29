{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 19,
      "title": "read_manifest が ZipFile を閉じずに戻る・例外を出す",
      "claim": "manifest が無いと `return None` で戻りますが、その前に `zf.close()` を呼んでいません。`zf.read` や `json.loads` が例外を出したとき (manifest が壊れた JSON や壊れたメンバーのとき) も閉じません。直後の `finally: os.remove(path)` がアーカイブの開いたハンドルとぶつかります。",
      "evidence": "モジュールの docstring (app/bundle.py:3-5) が守るべき条件として『読み取り関数はどれも、戻る前または例外を出す前にアーカイブを閉じる。開いたハンドルはファイルを使用中のままにし、Windows では削除が失敗する』と明記しています。既存の iter_records は `with zipfile.ZipFile(path) as zf:` で閉じていますが、read_manifest は with を使わず、close を呼ぶのは manifest があって JSON の解析に成功したときだけです。manifest の無い古い bundle はすべて、閉じない経路 (19行目) を通ります。CPython では関数を抜けた時点の参照カウントで閉じることが多いものの、それは実装依存です。例外の経路では、traceback が持つフレームが zf を生かしたまま finally の os.remove に進むので、Windows では PermissionError が出て本来の例外を隠し、bundle も消えません。これは不変条件『manifest の無い古い bundle はこれまでどおり取り込む』と『取り込めなかった bundle も削除する』を破ります。",
      "verification": "read_manifest を `with zipfile.ZipFile(path) as zf:` で書き直すことを提案します。確認の手順: (1) `python -W error::ResourceWarning -X dev -m pytest tests/test_bundle.py` などで、閉じていない ZipFile を検出する。(2) Windows で manifest の無い bundle と、manifest が不正な JSON の bundle に import_bundle を実行し、ファイルが削除されることと、元の例外がそのまま出ることを確かめる。(3) zipfile.ZipFile.close をモックして、どの経路でも呼ばれることを検査するテストを足す。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "app/bundle.py",
      "line": 39,
      "title": "版の判定で true や 1.0 が通り、dict でない manifest は AttributeError になる",
      "claim": "`manifest.get(\"version\") not in SUPPORTED_VERSIONS` は集合の等値判定なので、`{\"version\": true}` や `{\"version\": 1.0}` を版1として受け入れます。manifest が JSON の配列や文字列のときは `.get` で AttributeError になり、『対応していない版』の ValueError とは別の、原因の分かりにくいエラーになります。",
      "evidence": "Python では `True == 1` かつ `hash(True) == hash(1)` なので、`True in {1, 2}` も `1.0 in {1, 2}` も True です。`json.loads` は dict 以外も返すので、`list` に `.get` はありません。",
      "verification": "`import_bundle` に `{\"version\": true}`、`{\"version\": 1.0}`、`[1]` を manifest とする bundle を渡し、どれも ValueError で断られることを確かめるテストを足します。実装は `isinstance(manifest, dict)` と `type(version) is int` で判定します。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "tests/test_bundle.py",
      "line": 54,
      "title": "ハンドルを閉じているかと、壊れた manifest の扱いをテストしていない",
      "claim": "追加したテストは POSIX 上で os.remove が成功することしか見ていません。そのため R1 のハンドルリークを検出できません。manifest が不正な JSON の bundle が削除されることも確かめていません。",
      "evidence": "POSIX では開いたファイルも削除できるので、`assert not os.path.exists(path)` は zf が閉じていなくても通ります。test_read_manifest_of_an_older_bundle は戻り値の None しか見ていません。",
      "verification": "ResourceWarning をエラーに格上げした状態でテストを走らせるか、ZipFile.close の呼び出しを検査するテストを足します。manifest が不正な JSON のケースも足します。"
    }
  ]
}
