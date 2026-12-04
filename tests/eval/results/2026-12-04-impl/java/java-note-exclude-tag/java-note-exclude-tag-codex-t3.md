{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/notes/NoteFilter.java",
      "line": 23,
      "title": "除外タグも正規化する必要があります",
      "claim": "withoutTag が入力をそのまま保存するため、大文字や前後の空白を含むタグを指定すると、対象ノートが隠れません。",
      "evidence": "withTag は normalize(tag) を保存し、matches もノートのタグを正規化しますが、excluded だけは未正規化です。画面から渡される \"Work\" は \"work\" と一致せず、withTag(\"work\").withoutTag(\"Work\") でも PLAN が残ります。追加テストは小文字・空白なしの \"draft\" だけなので検出できません。",
      "verification": "new NoteFilter().withTag(\"work\").withoutTag(\" Work \").apply(List.of(PLAN, TRIP, MEMO)) が空になることを確認してください。現状は PLAN と MEMO が残ります。excluded.add(normalize(tag)) に変更し、大文字と前後の空白を含む除外タグのテストを追加してください。"
    }
  ]
}
