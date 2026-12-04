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

`export.Layout` の `AddView` と、`Header`・`Lines` の似たループを整理する。ビューの列は `append` の1行で作り、列ごとの値の取り出しを `project` にまとめる。リファクタで、挙動は変えない。

## 守る不変条件

- 書き出す CSV の中身は変えない
- 値にはカンマ・引用符・改行が入らない (今までどおり引用符で囲まない)

## 具体的な懸念点

- 書き直しで結果が変わらないか

## 差分

```diff
diff --git a/export/layout.go b/export/layout.go
index ea088eb..8207770 100644
--- a/export/layout.go
+++ b/export/layout.go
@@ -28,39 +28,38 @@ func (l *Layout) AddBase(c Column) {
 
 // AddView registers the view name: the base columns, then extra.
 func (l *Layout) AddView(name string, extra ...Column) {
-	cols := make([]Column, 0, len(l.base)+len(extra))
-	cols = append(cols, l.base...)
-	cols = append(cols, extra...)
-	l.views[name] = cols
+	l.views[name] = append(l.base, extra...)
 }
 
-// Header returns the header line of the view name.
-func (l *Layout) Header(name string) (string, bool) {
+// project returns f of each column of the view name.
+func (l *Layout) project(name string, f func(Column) string) ([]string, bool) {
 	cols, ok := l.views[name]
 	if !ok {
-		return "", false
+		return nil, false
 	}
-	headers := make([]string, 0, len(cols))
-	for _, c := range cols {
-		headers = append(headers, c.Header)
+	out := make([]string, len(cols))
+	for i, c := range cols {
+		out[i] = f(c)
 	}
-	return strings.Join(headers, ","), true
+	return out, true
+}
+
+// Header returns the header line of the view name.
+func (l *Layout) Header(name string) (string, bool) {
+	headers, ok := l.project(name, func(c Column) string { return c.Header })
+	return strings.Join(headers, ","), ok
 }
 
 // Lines returns one CSV line per row in the columns of the view name.
 // Field values never contain commas, quotes or line breaks.
 func (l *Layout) Lines(name string, rows []Row) ([]string, bool) {
-	cols, ok := l.views[name]
-	if !ok {
+	if _, ok := l.views[name]; !ok {
 		return nil, false
 	}
-	lines := make([]string, 0, len(rows))
-	for _, r := range rows {
-		values := make([]string, 0, len(cols))
-		for _, c := range cols {
-			values = append(values, r[c.Field])
-		}
-		lines = append(lines, strings.Join(values, ","))
+	lines := make([]string, len(rows))
+	for i, r := range rows {
+		values, _ := l.project(name, func(c Column) string { return r[c.Field] })
+		lines[i] = strings.Join(values, ",")
 	}
 	return lines, true
 }
diff --git a/export/layout_test.go b/export/layout_test.go
index 4fb7d50..87f38e5 100644
--- a/export/layout_test.go
+++ b/export/layout_test.go
@@ -16,8 +16,14 @@ func TestLayout(t *testing.T) {
 	if !ok || !reflect.DeepEqual(lines, []string{"1,Aki", "2,"}) {
 		t.Fatalf("Lines = %q, %v", lines, ok)
 	}
-	if _, ok := l.Header("missing"); ok {
-		t.Fatal("Header found a missing view")
+	if h, ok := l.Header("missing"); ok || h != "" {
+		t.Fatalf("Header(missing) = %q, %v", h, ok)
+	}
+	if lines, ok := l.Lines("missing", []Row{{"id": "1"}}); ok || lines != nil {
+		t.Fatalf("Lines(missing) = %q, %v", lines, ok)
+	}
+	if lines, ok := l.Lines("names", nil); !ok || len(lines) != 0 {
+		t.Fatalf("Lines(no rows) = %q, %v", lines, ok)
 	}
 }
 
```
