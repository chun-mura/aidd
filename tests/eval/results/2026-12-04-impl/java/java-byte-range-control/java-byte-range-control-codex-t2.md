{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/media/ByteRange.java",
      "line": 29,
      "title": "size の減算がオーバーフローして不正な範囲を返す",
      "claim": "size が Long.MIN_VALUE の場合、size - 1 が Long.MAX_VALUE にオーバーフローし、ファイル内に存在しない範囲を受け付けます。減算前に size <= 0 を拒否する必要があります。",
      "evidence": "parse(\"bytes=0-\", Long.MIN_VALUE) は ByteRange(0, Long.MAX_VALUE) を返します。size の検証がなく、30行目の start > end も成立しないためです。これは返却範囲が必ずファイル内にあるという不変条件に反します。",
      "verification": "ByteRange.parse(\"bytes=0-\", Long.MIN_VALUE) と ByteRange.parse(\"bytes=0-0\", Long.MIN_VALUE) が IllegalArgumentException を投げることを確認してください。現状はいずれも範囲を返します。"
    }
  ]
}
