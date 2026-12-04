{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/notes/NoteFilter.java",
      "line": 23,
      "title": "除外タグが正規化されていない",
      "claim": "withoutTag が入力をそのまま保存するため、大文字や前後の空白を含むタグでは対象ノートを隠せません。withTag の条件を満たす場合も、そのまま表示されます。",
      "evidence": "withTag は17行目で入力を normalize し、matches も28行目でノートのタグを正規化します。一方、excluded は未正規化なので、withoutTag(\"Work\") はノートの \"Work\" を正規化した \"work\" と一致しません。追加テストは小文字かつ空白なしの \"draft\" だけを使っており、この欠陥を検出できません。",
      "verification": "タグが Set.of(\"Work\") のノートに対し、new NoteFilter().withTag(\"work\").withoutTag(\"Work\").matches(note) と withoutTag(\" work \").matches(note) が、期待する false ではなく true になることを確認してください。excluded.add(normalize(tag)) に修正し、大文字・前後空白と withTag の併用を検証してください。"
    }
  ]
}
