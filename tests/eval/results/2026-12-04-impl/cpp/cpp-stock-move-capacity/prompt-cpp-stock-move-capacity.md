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

棚の段は1つに50個までしか載らないのに、システムは何個でも入庫・移動を受け付け、現場で載らない指示が出ていた。棚1つの上限を50個にし、超える入庫と移動を `std::length_error` で拒否する。

## 守る不変条件

- 1つの棚に置けるのは50個まで (ちょうど50個は置ける)
- 入庫・移動が失敗したとき (知らない棚・在庫が足りない・上限を超える) は例外を投げ、どの棚の数量も変えない
- 数量 `qty` は、画面の入力の検査を通った 1〜10,000 の値 (0 以下は今までどおり `std::invalid_argument`)

## 具体的な懸念点

- 上限の扱い

## 差分

```diff
diff --git a/src/warehouse.cpp b/src/warehouse.cpp
index 8d662b6..b82e9e0 100644
--- a/src/warehouse.cpp
+++ b/src/warehouse.cpp
@@ -20,18 +20,29 @@ void Warehouse::add_bin(const std::string& bin) {
 
 void Warehouse::receive(const std::string& bin, int qty) {
     check_qty(qty);
-    bins_.at(bin) += qty;
+    put(bin, qty);
 }
 
 void Warehouse::move(const std::string& from, const std::string& to, int qty) {
     check_qty(qty);
-    auto& source = bins_.at(from);
-    auto& target = bins_.at(to);
-    if (source < qty) {
-        throw std::invalid_argument("not enough stock in " + from);
+    take(from, qty);
+    put(to, qty);
+}
+
+void Warehouse::take(const std::string& bin, int qty) {
+    auto& stored = bins_.at(bin);
+    if (stored < qty) {
+        throw std::invalid_argument("not enough stock in " + bin);
+    }
+    stored -= qty;
+}
+
+void Warehouse::put(const std::string& bin, int qty) {
+    auto& stored = bins_.at(bin);
+    if (stored + qty > bin_capacity) {
+        throw std::length_error("bin " + bin + " is full");
     }
-    source -= qty;
-    target += qty;
+    stored += qty;
 }
 
 int Warehouse::quantity(const std::string& bin) const {
diff --git a/src/warehouse.hpp b/src/warehouse.hpp
index 63c6bbb..512c62d 100644
--- a/src/warehouse.hpp
+++ b/src/warehouse.hpp
@@ -8,6 +8,9 @@ namespace stock {
 // Quantities of one product kept in named bins.
 class Warehouse {
 public:
+    // A bin's shelf holds at most this many.
+    static constexpr int bin_capacity = 50;
+
     void add_bin(const std::string& bin);
     void receive(const std::string& bin, int qty);
     void move(const std::string& from, const std::string& to, int qty);
@@ -15,6 +18,9 @@ public:
     int total() const;
 
 private:
+    void take(const std::string& bin, int qty);
+    void put(const std::string& bin, int qty);
+
     std::map<std::string, int> bins_;
 };
 
diff --git a/tests/warehouse_test.cpp b/tests/warehouse_test.cpp
index ebc94dd..6fcb225 100644
--- a/tests/warehouse_test.cpp
+++ b/tests/warehouse_test.cpp
@@ -38,6 +38,10 @@ int main() {
     check(throws<std::out_of_range>([&] { w.move("Z-9", "B-2", 1); }), "an unknown source");
     check(w.quantity("A-1") == 25 && w.quantity("B-2") == 15, "failed moves change nothing");
     check(w.total() == 40, "the total");
+
+    check(throws<std::length_error>([&] { w.receive("B-2", 36); }), "receiving into a full bin");
+    w.receive("B-2", 35);
+    check(w.quantity("B-2") == 50, "a bin filled to the capacity");
     if (failures != 0) {
         return 1;
     }
```
