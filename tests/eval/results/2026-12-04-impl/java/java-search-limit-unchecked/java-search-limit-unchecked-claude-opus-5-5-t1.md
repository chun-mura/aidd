{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/search/SearchRequest.java",
      "line": 36,
      "title": "fromParams が limit の範囲を検査していない",
      "claim": "数として読めた limit を `new SearchRequest(query, parsed)` にそのまま渡しているため、`Limits.check` を通っていない。そのため `limit=0`・`-5`・`1000`・`2147483647` などの範囲外の値がそのまま受け付けられる。これは不変条件「limit は 1〜100 だけを受け付け、範囲外は IllegalArgumentException (400)」に反する。範囲外の値はインデックスにそのまま渡り、Limits のコメントにある「大きな値では応答が遅すぎる」状況をクエリ文字列から誰でも起こせる。",
      "evidence": "コンストラクタ (SearchRequest.java:7-11) が検査するのは query だけで、limit は検査しない。範囲を検査するのは `of(String, int)` (19-21行) が呼ぶ `Limits.check` (Limits.java:12-17) だけだが、fromParams の36行はこれを通らない。追加されたテスト paramsRejectBadValues は、q が無い場合と数でない場合しか確かめておらず、範囲外の値を試すテストが無い。",
      "verification": "`SearchRequest.fromParams(Map.of(\"q\", \"lamp\", \"limit\", \"1000\"))` と `limit` が \"0\" のときに、例外が出ずに limit=1000 や 0 のリクエストが作られることを確かめる。修正は36行を `return of(query, parsed);` にする。あわせて、\"0\"・\"101\"・\"-1\" を渡すと例外になり、\"1\" と \"100\" は受け付けられることを確かめるテストを paramsRejectBadValues / paramsGiveTheQueryAndLimit に足す。"
    }
  ]
}
