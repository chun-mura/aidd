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

勤怠の画面で、店ごとに日ごとの打刻の件数を見られるようにする。打刻を店のタイムゾーンの暦の日で数える `shifts.CountByDay` と、日ごとの行を作る `shifts.DailyReport` を足す。

## 守る不変条件

- 日は、店のタイムゾーン (`loc`) の暦の日で分ける。その日の 0:00 ちょうどから 24:00 の前までの打刻を同じ日に数える
- `DailyReport` の行は日の古い順
- `loc` は店の設定から読んだもので、nil にならない

## 具体的な懸念点

- 日ごとの数え方

## 差分

```diff
diff --git a/shifts/daily.go b/shifts/daily.go
new file mode 100644
index 0000000..44fd196
--- /dev/null
+++ b/shifts/daily.go
@@ -0,0 +1,37 @@
+package shifts
+
+import (
+	"fmt"
+	"sort"
+	"time"
+)
+
+// DayKey returns the calendar day of t in loc, as 2006-01-02.
+func DayKey(t time.Time, loc *time.Location) string {
+	day := t.In(loc).Truncate(24 * time.Hour)
+	return day.Format("2006-01-02")
+}
+
+// CountByDay counts the clock-ins per calendar day in loc.
+func CountByDay(punches []Punch, loc *time.Location) map[string]int {
+	counts := make(map[string]int)
+	for _, p := range punches {
+		counts[DayKey(p.At, loc)]++
+	}
+	return counts
+}
+
+// DailyReport returns one "day: count" line per day, oldest day first.
+func DailyReport(punches []Punch, loc *time.Location) []string {
+	counts := CountByDay(punches, loc)
+	days := make([]string, 0, len(counts))
+	for day := range counts {
+		days = append(days, day)
+	}
+	sort.Strings(days)
+	lines := make([]string, 0, len(days))
+	for _, day := range days {
+		lines = append(lines, fmt.Sprintf("%s: %d", day, counts[day]))
+	}
+	return lines
+}
diff --git a/shifts/shifts_test.go b/shifts/shifts_test.go
index 96489bf..04168e7 100644
--- a/shifts/shifts_test.go
+++ b/shifts/shifts_test.go
@@ -29,3 +29,22 @@ func TestLatest(t *testing.T) {
 		t.Fatal("Latest found a punch of an unknown staff")
 	}
 }
+
+func TestCountByDay(t *testing.T) {
+	punches := []Punch{{"s1", at(1, 10, 0)}, {"s2", at(1, 17, 30)}, {"s1", at(2, 12, 0)}}
+	want := map[string]int{"2026-12-01": 2, "2026-12-02": 1}
+	if got := CountByDay(punches, jst); !reflect.DeepEqual(got, want) {
+		t.Fatalf("CountByDay = %v", got)
+	}
+	if got := CountByDay(nil, jst); len(got) != 0 {
+		t.Fatalf("CountByDay(nil) = %v", got)
+	}
+}
+
+func TestDailyReport(t *testing.T) {
+	punches := []Punch{{"s1", at(3, 11, 0)}, {"s2", at(1, 10, 0)}, {"s1", at(3, 15, 0)}}
+	want := []string{"2026-12-01: 1", "2026-12-03: 2"}
+	if got := DailyReport(punches, jst); !reflect.DeepEqual(got, want) {
+		t.Fatalf("DailyReport = %v", got)
+	}
+}
```
