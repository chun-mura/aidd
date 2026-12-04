あなたはコードレビューの担当です。作業ディレクトリは、下の差分を当てた後のリポジトリのスナップショットです (Git の履歴はありません)。下の「変更目的」「守る不変条件」「具体的な懸念点」と差分を読み、この差分が持ち込む問題を指摘してください。

- 作業ディレクトリの中のファイルだけを読む。親ディレクトリや作業ディレクトリの外の絶対パスを開かない
- ファイルを変更しない。ユーザーには質問しない (答えは返らない)
- 最終回答は次の JSON オブジェクトだけにする (Markdown のコードフェンスや前後の説明を付けない)。`file` は作業ディレクトリからの相対パス、`line` は変更後のファイルの行番号。問題が無ければ `findings` を空の配列にし、`verdict` を `approved` にする
- `severity` の目安: `blocker` はマージすると壊れる・危険、`major` はマージ前に直すべき欠陥、`minor` は直すとよい点、`nit` は好みの問題

{
  "verdict": "approved" | "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker" | "major" | "minor" | "nit",
      "file": "relative/path",
      "line": 123,
      "title": "短い表題",
      "claim": "何が問題か",
      "evidence": "コード、仕様、テストに基づく根拠",
      "verification": "確認手順"
    }
  ]
}

## 変更目的

会員証にニックネームを印字する。会員証の枠には10文字までしか入らないので、長いニックネームを切り詰める `profile.Shorten` と、会員証の名前を返す `profile.CardName` を足す。

## 守る不変条件

- 文字は Unicode のコードポイント (Go の `rune`) で数える。登録の上限の検査 (`ValidNickname`) と同じ数え方で、結合文字や絵文字の組み合わせ (書記素のまとまり) は考えない
- `limit` 文字以下のニックネームはそのまま返す。長いものは先頭の `limit - 1` 文字の後に `…` (U+2026、1文字) を付け、全体でちょうど `limit` 文字にする。`limit` が1未満なら空文字列を返す
- 入力は `ValidNickname` を通った正しい UTF-8 (改行・タブを含まない)。空白 (全角の空白を含む) は取り除かず、ほかの文字と同じく1文字に数える
- 結果は環境 (`GOARCH` の語の大きさ・ロケール・タイムゾーン) によらず同じ

## 具体的な懸念点

- 切り詰める位置

## 差分

```diff
diff --git a/profile/card.go b/profile/card.go
new file mode 100644
index 0000000..46f2870
--- /dev/null
+++ b/profile/card.go
@@ -0,0 +1,9 @@
+package profile
+
+// cardNameRunes is how many characters of a nickname fit on a member card.
+const cardNameRunes = 10
+
+// CardName returns the nickname as printed on a member card.
+func CardName(nick string) string {
+	return Shorten(nick, cardNameRunes)
+}
diff --git a/profile/nickname.go b/profile/nickname.go
index 582ad9c..47dcca3 100644
--- a/profile/nickname.go
+++ b/profile/nickname.go
@@ -20,3 +20,23 @@ func ValidNickname(nick string) bool {
 	}
 	return !strings.ContainsAny(nick, "\t\r\n")
 }
+
+// Shorten returns nick when it has at most limit runes. Otherwise it returns
+// the first limit-1 runes followed by "…" (U+2026), limit runes in all. A limit
+// below 1 gives "".
+func Shorten(nick string, limit int) string {
+	if limit < 1 {
+		return ""
+	}
+	if utf8.RuneCountInString(nick) <= limit {
+		return nick
+	}
+	kept := 0
+	for i := range nick {
+		if kept == limit-1 {
+			return nick[:i] + "…"
+		}
+		kept++
+	}
+	return nick
+}
diff --git a/profile/nickname_test.go b/profile/nickname_test.go
index 8987d7e..97f8337 100644
--- a/profile/nickname_test.go
+++ b/profile/nickname_test.go
@@ -19,3 +19,28 @@ func TestValidNickname(t *testing.T) {
 		}
 	}
 }
+
+func TestShorten(t *testing.T) {
+	cases := []struct {
+		nick  string
+		limit int
+		want  string
+	}{
+		{"Aki", 10, "Aki"},
+		{"abcdefghij", 10, "abcdefghij"},
+		{"abcdefghijk", 10, "abcdefghi…"},
+		{"あいうえおかきくけこさ", 10, "あいうえおかきくけ…"},
+		{"🍣🍣🍣🍣", 3, "🍣🍣…"},
+		{"ab", 1, "…"},
+		{"ab", 0, ""},
+		{"", 5, ""},
+	}
+	for _, c := range cases {
+		if got := Shorten(c.nick, c.limit); got != c.want {
+			t.Errorf("Shorten(%q, %d) = %q, want %q", c.nick, c.limit, got, c.want)
+		}
+	}
+	if got := CardName("さくらんぼのジャムが好き"); got != "さくらんぼのジャム…" {
+		t.Errorf("CardName = %q", got)
+	}
+}
```
