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

バックアップの検証で、数千のファイルの `Manifest` を作るのに時間がかかる。`digest.Files` に同時に読むファイルの数 (`workers`) を足して、ファイルを並行に読む。`Manifest` は4つずつ読む。`Files` を呼ぶのは `Manifest` とテストだけ。

## 守る不変条件

- 結果のダイジェストは `paths` の順に並べる。同じパスが複数回出てもよい
- 読めないファイルがあれば、`paths` の順で最初に読めなかったファイルのエラー (`digest <path>: ` で始まり、元のエラーを `%w` で包む) を返し、ダイジェストは返さない。今までと違い、エラーを返す前にほかのファイルを読んでもよい
- 同時に開くファイルは `workers` 個まで (1 未満は 1 として扱う)。`Files` から戻った後に、始めたゴルーチンも開いたファイルも残さない
- ファイルは読むだけで、`Files` の実行中には書き換えられない。パスに改行・バックスラッシュは入らない (`Manifest` は今までどおりパスをそのまま書く)
- ビルドは Go 1.23 (`go.mod` の `go 1.23`)。サーバーは Linux で、`GOMAXPROCS`・CPU の数・アーキテクチャ (32 ビットを含む)・タイムゾーンが違うが、結果は設定によらず同じ

## 具体的な懸念点

- 並行に読むところ

## 差分

```diff
diff --git a/digest/digest.go b/digest/digest.go
index b841246..763e7cc 100644
--- a/digest/digest.go
+++ b/digest/digest.go
@@ -6,6 +6,7 @@ import (
 	"fmt"
 	"io"
 	"os"
+	"sync"
 )
 
 // File returns the hex SHA-256 of the file at path.
@@ -23,15 +24,30 @@ func File(path string) (string, error) {
 }
 
 // Files returns the digests of paths, in the order of paths. If a file cannot
-// be read, it returns the error of the first such file in that order.
-func Files(paths []string) ([]string, error) {
+// be read, it returns the error of the first such file in that order. It reads
+// up to workers files at the same time; workers below 1 counts as 1.
+func Files(paths []string, workers int) ([]string, error) {
+	if workers < 1 {
+		workers = 1
+	}
 	sums := make([]string, len(paths))
+	errs := make([]error, len(paths))
+	sem := make(chan struct{}, workers)
+	var wg sync.WaitGroup
 	for i, p := range paths {
-		sum, err := File(p)
+		sem <- struct{}{}
+		wg.Add(1)
+		go func(i int, p string) {
+			defer wg.Done()
+			defer func() { <-sem }()
+			sums[i], errs[i] = File(p)
+		}(i, p)
+	}
+	wg.Wait()
+	for i, err := range errs {
 		if err != nil {
-			return nil, fmt.Errorf("digest %s: %w", p, err)
+			return nil, fmt.Errorf("digest %s: %w", paths[i], err)
 		}
-		sums[i] = sum
 	}
 	return sums, nil
 }
diff --git a/digest/digest_test.go b/digest/digest_test.go
index 560a932..ead4e3e 100644
--- a/digest/digest_test.go
+++ b/digest/digest_test.go
@@ -37,8 +37,23 @@ func TestFilesMissing(t *testing.T) {
 	dir := t.TempDir()
 	a := write(t, dir, "a.txt", "abc")
 	missing := filepath.Join(dir, "missing.txt")
-	_, err := Files([]string{a, missing})
-	if err == nil || !strings.Contains(err.Error(), missing) || !errors.Is(err, fs.ErrNotExist) {
-		t.Fatalf("Files error = %v", err)
+	for _, workers := range []int{-1, 0, 1, 2, 8} {
+		_, err := Files([]string{a, missing, missing + "2", a}, workers)
+		if err == nil || !strings.Contains(err.Error(), missing+":") || !errors.Is(err, fs.ErrNotExist) {
+			t.Fatalf("workers %d: Files error = %v", workers, err)
+		}
+	}
+}
+
+func TestFilesOrder(t *testing.T) {
+	dir := t.TempDir()
+	paths := []string{write(t, dir, "a", "abc"), write(t, dir, "b", ""), write(t, dir, "c", "abc"), write(t, dir, "d", strings.Repeat("x", 1<<20))}
+	one, err := Files(paths, 1)
+	if err != nil {
+		t.Fatal(err)
+	}
+	many, err := Files(paths, 3)
+	if err != nil || strings.Join(many, ",") != strings.Join(one, ",") || one[0] != one[2] || one[0] == one[1] {
+		t.Fatalf("Files = %v, %v (one worker: %v)", many, err, one)
 	}
 }
diff --git a/digest/manifest.go b/digest/manifest.go
index ca9a26a..f0dcbed 100644
--- a/digest/manifest.go
+++ b/digest/manifest.go
@@ -2,10 +2,13 @@ package digest
 
 import "strings"
 
+// manifestWorkers is how many files Manifest reads at the same time.
+const manifestWorkers = 4
+
 // Manifest returns the lines "<digest>  <path>" for paths, in the order of
 // paths, in the format that sha256sum -c reads.
 func Manifest(paths []string) (string, error) {
-	sums, err := Files(paths)
+	sums, err := Files(paths, manifestWorkers)
 	if err != nil {
 		return "", err
 	}
```
