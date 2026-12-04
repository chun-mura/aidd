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

受付の画面で、会員が何日来たか・その日に来たかを見せたい。`gym::Attendance` に、来館した日数を返す `visit_days` と、その日に来たかを返す `came_on` を足す。受付の担当が名前を入力して照会する。

## 守る不変条件

- オーナーへの月次の報告は、今までどおり `members()` の会員を名前の順に並べる
- 同じ日に何度受付しても、その日は1日と数える

## 具体的な懸念点

- 照会の結果

## 差分

```diff
diff --git a/src/attendance.cpp b/src/attendance.cpp
index 101999b..9516374 100644
--- a/src/attendance.cpp
+++ b/src/attendance.cpp
@@ -15,4 +15,13 @@ std::vector<std::string> Attendance::members() const {
     return names;
 }
 
+std::size_t Attendance::visit_days(const std::string& member) {
+    return days_[member].size();
+}
+
+bool Attendance::came_on(const std::string& member, std::chrono::sys_days day) const {
+    const auto found = days_.find(member);
+    return found != days_.end() && found->second.contains(day);
+}
+
 }  // namespace gym
diff --git a/src/attendance.hpp b/src/attendance.hpp
index d1601aa..98b7120 100644
--- a/src/attendance.hpp
+++ b/src/attendance.hpp
@@ -1,6 +1,7 @@
 #pragma once
 
 #include <chrono>
+#include <cstddef>
 #include <map>
 #include <set>
 #include <string>
@@ -17,6 +18,11 @@ public:
     // to the owner lists these members.
     std::vector<std::string> members() const;
 
+    // For the front desk screen: on how many different days the member came,
+    // and whether the member came on the given day.
+    std::size_t visit_days(const std::string& member);
+    bool came_on(const std::string& member, std::chrono::sys_days day) const;
+
 private:
     std::map<std::string, std::set<std::chrono::sys_days>> days_;
 };
diff --git a/tests/attendance_test.cpp b/tests/attendance_test.cpp
index 2601a0d..b70a13d 100644
--- a/tests/attendance_test.cpp
+++ b/tests/attendance_test.cpp
@@ -23,6 +23,13 @@ int main() {
     log.check_in("aoki", sys_days{2026y / 11 / 2});
     log.check_in("mori", sys_days{2026y / 11 / 3});
     check(log.members() == std::vector<std::string>{"aoki", "mori"}, "members by name");
+
+    log.check_in("mori", sys_days{2026y / 11 / 3});
+    check(log.visit_days("mori") == 2, "a second check-in on the same day counts once");
+    check(log.visit_days("aoki") == 1, "one day");
+    check(log.came_on("aoki", sys_days{2026y / 11 / 2}), "came on that day");
+    check(!log.came_on("aoki", sys_days{2026y / 11 / 3}), "did not come on that day");
+    check(!log.came_on("ueda", sys_days{2026y / 11 / 3}), "someone who never came");
     if (failures != 0) {
         return 1;
     }
```
