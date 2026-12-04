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

ログを見ても、どのユーザーのどの操作で起きたエラーかが分からない。`prefs.Store` のエラーに操作名とユーザー ID を足す。`ErrNotFound`・`ErrBadID`・`ErrBadDigest` は `%w` で包み、`errors.Is` で判定できるようにする。

## 守る不変条件

- エラーの文言のほかは、設定画面とメールの送信の挙動を変えない

## 具体的な懸念点

- エラーの包み方

## 差分

```diff
diff --git a/prefs/prefs_test.go b/prefs/prefs_test.go
index 1f814fa..e6d3afa 100644
--- a/prefs/prefs_test.go
+++ b/prefs/prefs_test.go
@@ -1,6 +1,10 @@
 package prefs
 
-import "testing"
+import (
+	"errors"
+	"strings"
+	"testing"
+)
 
 func TestStoreRoundTrip(t *testing.T) {
 	st := NewStore()
@@ -16,13 +20,17 @@ func TestStoreRoundTrip(t *testing.T) {
 
 func TestStoreErrors(t *testing.T) {
 	st := NewStore()
-	if _, err := st.Get("nobody"); err != ErrNotFound {
+	if _, err := st.Get("nobody"); !errors.Is(err, ErrNotFound) || !strings.Contains(err.Error(), `get "nobody"`) {
 		t.Fatalf("Get(nobody) error = %v", err)
 	}
-	if _, err := st.Get("a b"); err != ErrBadID {
+	if _, err := st.Get("a b"); !errors.Is(err, ErrBadID) || !strings.Contains(err.Error(), `get "a b"`) {
 		t.Fatalf("Get(a b) error = %v", err)
 	}
-	if err := st.Put("u1", Prefs{Digest: "hourly"}); err != ErrBadDigest {
+	if err := st.Put("", Prefs{Digest: "off"}); !errors.Is(err, ErrBadID) || !strings.Contains(err.Error(), `put ""`) {
+		t.Fatalf("Put(empty id) error = %v", err)
+	}
+	err := st.Put("u1", Prefs{Digest: "hourly"})
+	if !errors.Is(err, ErrBadDigest) || !strings.Contains(err.Error(), `put "u1": digest "hourly"`) {
 		t.Fatalf("Put(hourly) error = %v", err)
 	}
 }
diff --git a/prefs/store.go b/prefs/store.go
index b1b0e85..901fb16 100644
--- a/prefs/store.go
+++ b/prefs/store.go
@@ -2,6 +2,7 @@ package prefs
 
 import (
 	"errors"
+	"fmt"
 	"strings"
 	"sync"
 )
@@ -39,29 +40,31 @@ func checkID(id string) error {
 	return nil
 }
 
-// Get returns the saved preferences of id.
+// Get returns the saved preferences of id. The errors name the operation and
+// the user, and wrap ErrBadID and ErrNotFound for errors.Is.
 func (s *Store) Get(id string) (Prefs, error) {
 	if err := checkID(id); err != nil {
-		return Prefs{}, err
+		return Prefs{}, fmt.Errorf("get %q: %w", id, err)
 	}
 	s.mu.Lock()
 	defer s.mu.Unlock()
 	p, ok := s.data[id]
 	if !ok {
-		return Prefs{}, ErrNotFound
+		return Prefs{}, fmt.Errorf("get %q: %w", id, ErrNotFound)
 	}
 	return p, nil
 }
 
-// Put saves the preferences of id.
+// Put saves the preferences of id. The errors name the operation and the
+// user, and wrap ErrBadID and ErrBadDigest for errors.Is.
 func (s *Store) Put(id string, p Prefs) error {
 	if err := checkID(id); err != nil {
-		return err
+		return fmt.Errorf("put %q: %w", id, err)
 	}
 	switch p.Digest {
 	case "daily", "weekly", "off":
 	default:
-		return ErrBadDigest
+		return fmt.Errorf("put %q: digest %q: %w", id, p.Digest, ErrBadDigest)
 	}
 	s.mu.Lock()
 	defer s.mu.Unlock()
```
