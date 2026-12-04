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

カートに商品を足す `add_line` (`app/cart.py`) で、SKU と数量を検査し、不正な入力を `ValueError` で断る。

## 守る不変条件

- SKU は英大文字と数字だけの1〜12文字。前後の空白や改行を含むものは不正
- 1回に足す数量は1以上の整数。`bool` と `float` は不正
- 1つの SKU のカート内の数量は `MAX_QTY` (99) を超えない
- 不正な入力では `ValueError` を投げ、渡されたカートは変えない
- `remove_line` の挙動は変えない

## 具体的な懸念点

- 入力の型と範囲、境界の値の扱い

## 差分

```diff
diff --git a/app/cart.py b/app/cart.py
index 2b70148..4b63296 100644
--- a/app/cart.py
+++ b/app/cart.py
@@ -1,10 +1,22 @@
 """Shopping cart lines. A cart maps a SKU to its quantity."""
+import re
 
 MAX_QTY = 99
+SKU_PATTERN = re.compile(r"[A-Z0-9]{1,12}")
 
 
 def add_line(cart: dict, sku: str, qty: int) -> dict:
-    """Return a new cart with qty more of sku. The given cart is not changed."""
+    """Return a new cart with qty more of sku. The given cart is not changed.
+
+    Raises ValueError for a malformed SKU, a quantity that is not a whole number
+    of 1 or more, or a line that would go over MAX_QTY.
+    """
+    if not isinstance(sku, str) or not SKU_PATTERN.fullmatch(sku):
+        raise ValueError(f"bad SKU: {sku!r}")
+    if isinstance(qty, bool) or not isinstance(qty, int):
+        raise ValueError(f"quantity must be a whole number: {qty!r}")
+    if not 1 <= qty <= MAX_QTY - cart.get(sku, 0):
+        raise ValueError(f"quantity out of range for {sku}: {qty}")
     updated = dict(cart)
     updated[sku] = updated.get(sku, 0) + qty
     return updated
diff --git a/tests/test_cart.py b/tests/test_cart.py
index 6201703..a0a95b4 100644
--- a/tests/test_cart.py
+++ b/tests/test_cart.py
@@ -18,3 +18,34 @@ def test_the_given_cart_is_not_changed():
 
 def test_remove_a_line():
     assert remove_line({"A100": 2, "B200": 1}, "A100") == {"B200": 1}
+
+
+def rejects(sku, qty, cart=None):
+    cart = {"A100": 2} if cart is None else cart
+    before = dict(cart)
+    try:
+        add_line(cart, sku, qty)
+    except ValueError:
+        assert cart == before
+        return True
+    return False
+
+
+def test_rejects_a_malformed_sku():
+    for sku in ["", "a100", "A-100", "A100\n", " A100", "ABCDEFGHIJKLM", None]:
+        assert rejects(sku, 1), sku
+
+
+def test_accepts_the_longest_sku():
+    assert add_line({}, "ABCDEFGHIJKL", 1) == {"ABCDEFGHIJKL": 1}
+
+
+def test_rejects_a_quantity_that_is_not_a_whole_number():
+    for qty in [0, -1, 1.0, "1", True, None]:
+        assert rejects("A100", qty), qty
+
+
+def test_a_line_stops_at_the_maximum():
+    assert add_line({"A100": 98}, "A100", 1) == {"A100": 99}
+    assert rejects("A100", 1, {"A100": 99})
+    assert rejects("B200", 100, {})
```
