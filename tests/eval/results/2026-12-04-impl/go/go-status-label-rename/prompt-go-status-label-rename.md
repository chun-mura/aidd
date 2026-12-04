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

ほかのパッケージの型 (配送業者・倉庫) は、利用者に見せるラベルを `Label()` で返している。名前をそろえて、`parcel.Status.String` を `Label` に改名する。名前だけの変更で、挙動は変えない。

## 守る不変条件

- `Label` が返す文言と、`ParseStatus` が受け付ける文言は変えない (検索の絞り込みが使う)

## 具体的な懸念点

- 改名の漏れが無いか

## 差分

```diff
diff --git a/parcel/status.go b/parcel/status.go
index ecb71c6..d58814b 100644
--- a/parcel/status.go
+++ b/parcel/status.go
@@ -12,8 +12,8 @@ const (
 
 var all = []Status{Pending, Shipped, Delivered, Returned}
 
-// String returns the label shown to customers.
-func (s Status) String() string {
+// Label returns the label shown to customers.
+func (s Status) Label() string {
 	switch s {
 	case Pending:
 		return "pending"
@@ -30,7 +30,7 @@ func (s Status) String() string {
 // ParseStatus returns the status whose label is label.
 func ParseStatus(label string) (Status, bool) {
 	for _, s := range all {
-		if s.String() == label {
+		if s.Label() == label {
 			return s, true
 		}
 	}
@@ -41,7 +41,7 @@ func ParseStatus(label string) (Status, bool) {
 func Labels() []string {
 	labels := make([]string, 0, len(all))
 	for _, s := range all {
-		labels = append(labels, s.String())
+		labels = append(labels, s.Label())
 	}
 	return labels
 }
diff --git a/parcel/status_test.go b/parcel/status_test.go
index 03c8012..78788b7 100644
--- a/parcel/status_test.go
+++ b/parcel/status_test.go
@@ -5,20 +5,20 @@ import (
 	"testing"
 )
 
-func TestString(t *testing.T) {
-	if Shipped.String() != "shipped" || Returned.String() != "returned" {
-		t.Fatalf("labels: %s, %s", Shipped.String(), Returned.String())
+func TestLabel(t *testing.T) {
+	if Shipped.Label() != "shipped" || Returned.Label() != "returned" {
+		t.Fatalf("labels: %s, %s", Shipped.Label(), Returned.Label())
 	}
-	if Status(9).String() != "unknown" {
-		t.Fatalf("Status(9) = %s", Status(9).String())
+	if Status(9).Label() != "unknown" {
+		t.Fatalf("Status(9) = %s", Status(9).Label())
 	}
 }
 
 func TestParseStatus(t *testing.T) {
 	for _, s := range all {
-		got, ok := ParseStatus(s.String())
+		got, ok := ParseStatus(s.Label())
 		if !ok || got != s {
-			t.Errorf("ParseStatus(%s) = %d, %v", s.String(), got, ok)
+			t.Errorf("ParseStatus(%s) = %d, %v", s.Label(), got, ok)
 		}
 	}
 	if _, ok := ParseStatus("Shipped"); ok {
```
