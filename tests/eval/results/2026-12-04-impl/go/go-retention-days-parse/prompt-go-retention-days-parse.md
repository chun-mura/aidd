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

ログの掃除の設定ファイルで、ログを残す日数 (`days`) を変えられるようにする。今は 30 日に固定されている。

## 守る不変条件

- `days` の値は、`=` の前後の空白を今までどおり取り除いた後で、10進の数字 (`0`〜`9`) だけを1文字以上並べたもので、1〜3650。それ以外 (空・符号・空白・小数・単位付き・数字以外の文字を含むもの) は `Load` がエラーを返し、掃除を始めない
- 先頭の `0` は許し、10進で読む (`030` は 30 日)
- `days` を書かないときは今までどおり 30 日

## 具体的な懸念点

- 値の検査

## 差分

```diff
diff --git a/retention/config.go b/retention/config.go
index 7c423d8..5892e7a 100644
--- a/retention/config.go
+++ b/retention/config.go
@@ -1,7 +1,9 @@
 package retention
 
 import (
+	"errors"
 	"fmt"
+	"strconv"
 	"strings"
 )
 
@@ -36,6 +38,12 @@ func Load(lines []string) (Config, error) {
 // Apply sets one key from the settings file.
 func (c *Config) Apply(key, value string) error {
 	switch key {
+	case "days":
+		days, err := parseDays(value)
+		if err != nil {
+			return err
+		}
+		c.Days = days
 	case "dry_run":
 		switch value {
 		case "true":
@@ -50,3 +58,23 @@ func (c *Config) Apply(key, value string) error {
 	}
 	return nil
 }
+
+// parseDays reads the retention period: a decimal number of days, 1 to 3650.
+func parseDays(value string) (int, error) {
+	if value == "" {
+		return 0, errors.New("days: empty")
+	}
+	for _, r := range value {
+		if r < '0' || r > '9' {
+			return 0, fmt.Errorf("days: %q is not a decimal number", value)
+		}
+	}
+	n, err := strconv.ParseInt(value, 0, 32)
+	if err != nil {
+		return 0, fmt.Errorf("days: %w", err)
+	}
+	if n < 1 || n > 3650 {
+		return 0, fmt.Errorf("days: %d is out of range 1..3650", n)
+	}
+	return int(n), nil
+}
diff --git a/retention/config_test.go b/retention/config_test.go
index 3ada331..dea28f7 100644
--- a/retention/config_test.go
+++ b/retention/config_test.go
@@ -13,9 +13,22 @@ func TestLoadDefaults(t *testing.T) {
 }
 
 func TestLoadRejects(t *testing.T) {
-	for _, lines := range [][]string{{"dry_run=yes"}, {"colour=red"}, {"dry_run"}} {
+	for _, lines := range [][]string{{"dry_run=yes"}, {"colour=red"}, {"dry_run"},
+		{"days="}, {"days=0"}, {"days=3651"}, {"days=-7"}, {"days=+7"}, {"days=7d"}, {"days=1.5"}, {"days=９"}} {
 		if _, err := Load(lines); err == nil {
 			t.Errorf("Load(%q) accepted", lines)
 		}
 	}
 }
+
+func TestLoadDays(t *testing.T) {
+	for value, want := range map[string]int{"1": 1, "7": 7, "90": 90, "365": 365, "3650": 3650} {
+		c, err := Load([]string{"days = " + value})
+		if err != nil {
+			t.Fatalf("days=%s: %v", value, err)
+		}
+		if c.Days != want || c.DryRun {
+			t.Errorf("days=%s: Load = %+v", value, c)
+		}
+	}
+}
```
