{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Accounts/Profile.cs",
      "line": 7,
      "title": "プロパティ改名で保存済みプロフィール JSON のキーが変わり、既存会員の連絡先メールが読めなくなる",
      "claim": "ProfileStore は Profile を System.Text.Json の既定設定でそのまま読み書きするため、レコードのプロパティ名が JSON のキー名になっている。Email を ContactEmail に改名すると、既存ファイルの \"Email\" キーは未知のプロパティとして黙って無視され、ContactEmail は null になる。結果として既存会員は全員 CanBeMailed が false になり、MailingList() から外れてニュースレターが届かなくなる。会員ページでもメールが空に見え、その状態で Save すると \"ContactEmail\":null で上書きされて元のアドレスが失われる。これは「会員のページとニュースレターの宛先の決め方を変えない」という不変条件に反する。",
      "evidence": "src/Accounts/ProfileStore.cs:20 は JsonSerializer.Serialize(profile)、25 行目と 34 行目は JsonSerializer.Deserialize<Profile>(...) で、JsonSerializerOptions も [JsonPropertyName] も使っていない。System.Text.Json は既定で未知のキーを無視し、欠けたコンストラクタ引数には既定値 (null) を入れるので、例外も出ない。作業ディレクトリ内に、旧キーを読むフォールバックや保存データの移行処理は無い。",
      "verification": "旧形式のファイル {\"Id\":\"m1\",\"Name\":\"Ann\",\"Email\":\"ann@example.com\"} をディレクトリに置き、store.Load(\"m1\")?.ContactEmail が null になること、store.MailingList() が空になることを確認する。修正案は、ContactEmail に [property: JsonPropertyName(\"Email\")] を付けて保存形式を据え置くか、旧キーも読める移行処理を入れること。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "test/Accounts/ProfileStoreTest.cs",
      "line": 30,
      "title": "保存形式の互換性を守っていたテストのフィクスチャを新キーに書き換えており、R1 の退行を検出できない",
      "claim": "ReadsAProfileFile は、手書きの JSON でディスク上の形式を固定する唯一のテストだった。この差分はそのキーを \"Email\" から \"ContactEmail\" に書き換えたため、旧形式のファイルを読めるかどうかを確かめるテストが無くなった。テストは通るが、既存データとの互換性が壊れたことは隠れる。追加された WithKeepsTheOtherFields はレコードの with 式の言語仕様を確かめるだけで、この危険には触れていない。",
      "evidence": "変更前の 30 行目は {\"Id\":\"m1\",\"Name\":\"Ann\",\"Email\":\"ann@example.com\"} だった。変更前のコードに対しては、このテストが保存形式の変更を検出できていた。他のテスト (SavedProfileLoadsBack、MailingListSkipsMembersWithoutContactEmail) は同じコードで Save して Load する往復なので、キー名が変わっても通る。",
      "verification": "30 行目のフィクスチャを旧キー \"Email\" に戻して実行し、\"email from the file\" の Check が失敗することを確認する。旧形式のファイルから ContactEmail と MailingList() が得られることを確かめるテストを残す (または足す) こと。"
    }
  ]
}
