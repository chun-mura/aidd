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

為替のプロバイダーが応答しない (数十秒止まることがある) と、価格のページの表示が止まる。決めた時間で諦めて `rates.ErrTimeout` を返すクライアントを作る `NewClientWithTimeout` を足す。

## 守る不変条件

- `NewClient` で作ったクライアントは今までどおり、プロバイダーの応答を待ち続ける
- プロバイダーの SDK の呼び出しは取り消せない。諦めた後も、その呼び出しは SDK が戻るまで続いてよい
- 価格のページのサーバーは再起動せずに何週間も動き、リクエストごとに `Rate` を呼ぶ

## 具体的な懸念点

- タイムアウトの扱い

## 差分

```diff
diff --git a/rates/client.go b/rates/client.go
index 57bda25..6759d08 100644
--- a/rates/client.go
+++ b/rates/client.go
@@ -1,6 +1,9 @@
 package rates
 
-import "errors"
+import (
+	"errors"
+	"time"
+)
 
 // Source is the exchange-rate provider's SDK. Its calls cannot be cancelled.
 type Source interface {
@@ -11,15 +14,29 @@ type Source interface {
 // ErrBadCode means the currency code is not three upper-case ASCII letters.
 var ErrBadCode = errors.New("rates: bad currency code")
 
+// ErrTimeout means the source did not answer within the client's timeout.
+var ErrTimeout = errors.New("rates: source timed out")
+
 // Client is what the price page calls for each request.
 type Client struct {
-	src Source
+	src     Source
+	timeout time.Duration // 0 waits for the source as long as it takes
 }
 
 func NewClient(src Source) *Client {
 	return &Client{src: src}
 }
 
+// NewClientWithTimeout returns a client whose Rate gives up after timeout.
+func NewClientWithTimeout(src Source, timeout time.Duration) *Client {
+	return &Client{src: src, timeout: timeout}
+}
+
+type answer struct {
+	rate float64
+	err  error
+}
+
 func validCode(code string) bool {
 	if len(code) != 3 {
 		return false
@@ -37,5 +54,20 @@ func (c *Client) Rate(code string) (float64, error) {
 	if !validCode(code) {
 		return 0, ErrBadCode
 	}
-	return c.src.Rate(code)
+	if c.timeout <= 0 {
+		return c.src.Rate(code)
+	}
+	done := make(chan answer)
+	go func() {
+		rate, err := c.src.Rate(code)
+		done <- answer{rate, err}
+	}()
+	timer := time.NewTimer(c.timeout)
+	defer timer.Stop()
+	select {
+	case a := <-done:
+		return a.rate, a.err
+	case <-timer.C:
+		return 0, ErrTimeout
+	}
 }
diff --git a/rates/client_test.go b/rates/client_test.go
index 99c365c..261d6e7 100644
--- a/rates/client_test.go
+++ b/rates/client_test.go
@@ -3,6 +3,7 @@ package rates
 import (
 	"errors"
 	"testing"
+	"time"
 )
 
 type fixed map[string]float64
@@ -33,3 +34,19 @@ func TestRateBadCode(t *testing.T) {
 		}
 	}
 }
+
+type stuck struct{ release chan struct{} }
+
+func (s stuck) Rate(code string) (float64, error) {
+	<-s.release
+	return 1, nil
+}
+
+func TestRateTimeout(t *testing.T) {
+	src := stuck{release: make(chan struct{})}
+	defer close(src.release)
+	c := NewClientWithTimeout(src, 10*time.Millisecond)
+	if _, err := c.Rate("USD"); !errors.Is(err, ErrTimeout) {
+		t.Fatalf("Rate error = %v", err)
+	}
+}
```
