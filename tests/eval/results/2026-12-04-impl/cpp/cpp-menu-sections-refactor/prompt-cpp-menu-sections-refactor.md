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

`Menu` だけがセクションを `std::deque` で持っており、ほかのクラス (`std::vector`) と書き方がそろっていない。`std::vector` にそろえ、検索と数え上げを `<algorithm>`・`<numeric>` で書き直す。リファクタで、挙動は変えない。

## 守る不変条件

- 印字されるメニューの中身は変えない

## 具体的な懸念点

- 書き直しで結果が変わらないか

## 差分

```diff
diff --git a/src/menu.cpp b/src/menu.cpp
index 81810f1..08581b2 100644
--- a/src/menu.cpp
+++ b/src/menu.cpp
@@ -1,5 +1,7 @@
 #include "menu.hpp"
 
+#include <algorithm>
+#include <numeric>
 #include <utility>
 
 namespace cafe {
@@ -9,25 +11,17 @@ void Section::add(std::string name, int price_yen) {
 }
 
 Section& Menu::add_section(std::string title) {
-    sections_.push_back(Section{std::move(title), {}});
-    return sections_.back();
+    return sections_.emplace_back(Section{std::move(title), {}});
 }
 
 const Section* Menu::find(std::string_view title) const {
-    for (const auto& section : sections_) {
-        if (section.title == title) {
-            return &section;
-        }
-    }
-    return nullptr;
+    const auto it = std::ranges::find(sections_, title, &Section::title);
+    return it == sections_.end() ? nullptr : &*it;
 }
 
 std::size_t Menu::item_count() const {
-    std::size_t count = 0;
-    for (const auto& section : sections_) {
-        count += section.items.size();
-    }
-    return count;
+    return std::accumulate(sections_.begin(), sections_.end(), std::size_t{0},
+                           [](std::size_t count, const Section& section) { return count + section.items.size(); });
 }
 
 Menu build_lunch_menu() {
diff --git a/src/menu.hpp b/src/menu.hpp
index a819803..bcaaa21 100644
--- a/src/menu.hpp
+++ b/src/menu.hpp
@@ -1,7 +1,6 @@
 #pragma once
 
 #include <cstddef>
-#include <deque>
 #include <string>
 #include <string_view>
 #include <vector>
@@ -27,7 +26,7 @@ public:
     std::size_t item_count() const;
 
 private:
-    std::deque<Section> sections_;
+    std::vector<Section> sections_;
 };
 
 // The menu printed for the lunch hours.
diff --git a/tests/menu_test.cpp b/tests/menu_test.cpp
index 118293f..e455b41 100644
--- a/tests/menu_test.cpp
+++ b/tests/menu_test.cpp
@@ -23,6 +23,13 @@ int main() {
     check(soups != nullptr && soups->items.size() == 1, "a section by title");
     check(soups != nullptr && soups->items.front().price_yen == 300, "an item's price");
     check(menu.item_count() == 2, "all items");
+
+    check(menu.find("Desserts") == nullptr, "a missing section");
+    check(menu.find("soups") == nullptr, "titles are case-sensitive");
+    menu.add_section("Desserts");
+    check(menu.find("Desserts") != nullptr && menu.find("Desserts")->items.empty(), "an empty section");
+    check(menu.item_count() == 2, "an empty section adds no items");
+    check(cafe::Menu{}.item_count() == 0, "an empty menu");
     if (failures != 0) {
         return 1;
     }
```
