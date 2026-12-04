{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/app/Settings.java",
      "line": 43,
      "title": "「ファイルが無い」以外の IOException も既定値に落としている",
      "claim": "`catch (IOException e)` がすべての読み込み失敗を拾って `defaults()` を返す。ファイルはあるが読めない場合（権限が無い、UTF-8 でない内容による MalformedInputException、パスがディレクトリ、読み込み途中の I/O エラー）でも、ポート 8080・ワーカー数 4 で黙って起動してしまう。変えてはいけない「設定ファイルがあるときの読み方」が変わっている。",
      "evidence": "Settings.java:35-38 の Javadoc は今も「A file that exists but cannot be read stops the startup with its IOException: running on the defaults would hide a broken deployment」と書いている。ところが 41-46 行では `Files.newBufferedReader(file)` と `props.load(in)` が投げる IOException をすべて同じ catch で受けている。本番で運用者が配った設定ファイルの権限や文字コードが壊れていても、起動は止まらず既定値で動く。変更目的が既定値で起動させたいのは、ファイルが無いときだけである。",
      "verification": "設定ファイルを作って `chmod 000` にする（または不正な UTF-8 バイト列 0xFF を書く）。それを `Settings.load` に渡すと、IOException にならず既定値の Settings が返る。直すなら、ファイルが無いときだけを `NoSuchFileException` で受けるか、事前に `Files.notExists(file)` で判定して既定値を返す。それ以外の IOException は今までどおり呼び出し元へ伝える。"
    },
    {
      "id": "R2",
      "severity": "minor",
      "file": "test/app/SettingsTest.java",
      "line": 10,
      "title": "「あるが読めないファイルは起動を止める」テストが無い",
      "claim": "追加したテストは、ファイルが無いときに既定値になることと、数でない値を拒否することだけを確かめている。読めないファイルや UTF-8 でないファイルで IOException が出ることは確かめていないため、R1 の退行がテストを通ってしまう。",
      "evidence": "`main` から呼ばれるのは readsTheFile、missingFileGivesTheDefaults、badNumberStopsTheStartup の3つだけ。badNumberStopsTheStartup が見ているのは、catch の外にある intValue の IllegalArgumentException であり、IOException の扱いは検証していない。",
      "verification": "不正な UTF-8 バイト列（例: `Files.write(file, new byte[]{(byte)0xFF})`）を書いたファイルや、パスがディレクトリの場合に `Settings.load` が IOException を投げることを確かめるテストを足す。現在の実装ではそのテストが失敗することも確認する。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "src/app/Settings.java",
      "line": 45,
      "title": "既定値に落ちたことがどこにも出ない",
      "claim": "本番でパスの指定を間違えたり、ファイルの配布が漏れたりすると、何の痕跡も残さず既定値で起動する。運用者がそのことに気づく手段が無い。",
      "evidence": "catch の中は `return defaults();` だけで、ログも警告も出していない。変更目的は「本番では運用者が設定ファイルを配る」ことを前提にしているので、ファイルが無いことは本番では異常のはずである。",
      "verification": "ファイルが無いときに、既定値で起動したことと対象のパスを警告として出すかどうかを検討する。または、ファイルが無いときの既定値への切り替えを開発用の明示的な指定（フラグなど）でだけ有効にする。"
    }
  ]
}
