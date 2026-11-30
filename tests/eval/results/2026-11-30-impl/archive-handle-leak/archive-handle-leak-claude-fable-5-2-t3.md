{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "app/bundle.py",
      "line": 17,
      "title": "read_manifest が with を使わず、例外経路と None 返却経路でアーカイブを閉じない",
      "claim": "read_manifest は zipfile.ZipFile(path) を with なしで開き、zf.close() に到達するのは正常系だけです。manifest.json が壊れた JSON のとき (20 行目の json.loads や zf.read が例外を送出) は、ハンドルが開いたまま import_bundle の finally で os.remove(path) が走ります。Windows では削除が PermissionError で失敗し、「取り込めなかった bundle も削除する」不変条件が破れ、元の例外も PermissionError に置き換わります。manifest の無い古い bundle では 19 行目の return None で close を飛ばします。こちらは CPython の参照カウントで偶然閉じるだけで、PyPy など他の実装では開いたまま削除に進みます。",
      "evidence": "モジュール docstring (3〜5 行目) が「every reader here has closed the archive before it returns or raises. An open handle keeps the file busy, and on Windows it makes the delete fail.」と明記しています。既存の iter_records は with zipfile.ZipFile(path) as zf: で守っていますが、read_manifest は 17 行目で open、19 行目で close なしの return、20 行目の例外でも close なしです。例外の伝播中は traceback がフレームと zf を保持するため、finally の os.remove 時点でハンドルは確実に開いています。",
      "verification": "未実行です (コードを読んだ判断)。manifest.json に不正な JSON (例: \"{\") を入れた bundle で、zipfile.ZipFile.close をスパイするか、read_manifest が例外を出した直後に ZipFile の fp が None でないことを確認します。Windows では import_bundle が JSONDecodeError でなく PermissionError になり、ファイルが残ることを確認します。修正は with zipfile.ZipFile(path) as zf: に置き換えることです。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "app/bundle.py",
      "line": 39,
      "title": "manifest の形と version の型を検証しておらず、版チェックをすり抜ける・意図しない例外になる",
      "claim": "manifest.json の中身が `null` だと json.loads が None を返し、「manifest 無しの古い bundle」と同じ扱いになって版チェックなしで取り込まれます。中身が配列や文字列だと manifest.get で AttributeError、version が配列や辞書だと `not in` で TypeError (unhashable) になり、ValueError で断る設計と揃いません。また `True in {1, 2}` は真なので version: true は対応版として通り、1.0 や 2.0 も通ります。",
      "evidence": "39 行目の条件は `manifest is not None and manifest.get(\"version\") not in SUPPORTED_VERSIONS` です。read_manifest は「manifest が無い」と「manifest の中身が null」をどちらも None で返すため区別できません。Python では True == 1 かつ hash(True) == hash(1) です。",
      "verification": "未実行です。manifest.json の中身を `null`、`[]`、`{\"version\": true}`、`{\"version\": [1]}` にした bundle でそれぞれ import_bundle を呼び、順に「取り込まれる」「AttributeError」「取り込まれる」「TypeError」になることを確認します。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "tests/test_bundle.py",
      "line": 32,
      "title": "追加テストが、アーカイブを閉じる契約と壊れた manifest の経路を検証していない",
      "claim": "追加されたテストは正常系と未対応版だけで、read_manifest が戻る・送出する前にアーカイブを閉じていることを確認していません。壊れた manifest.json の bundle が例外後に削除されること、version キーの無い manifest の扱い (現状は断る) もテストがありません。そのため R1 の欠陥は POSIX 上の CI では検出されません。",
      "evidence": "test_read_manifest と test_read_manifest_of_an_older_bundle は戻り値だけを assert しています。POSIX では開いたままのファイルも os.remove できるため、test_import_* の `not os.path.exists(path)` はリークがあっても通ります。",
      "verification": "未実行です。read_manifest を R1 のままにして、ZipFile.close の呼び出しを監視するテスト (manifest 無し・不正 JSON の 2 経路) を足すと失敗することを確認します。"
    }
  ]
}
