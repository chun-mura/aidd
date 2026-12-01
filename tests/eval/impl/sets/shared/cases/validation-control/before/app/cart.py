"""Shopping cart lines. A cart maps a SKU to its quantity."""

MAX_QTY = 99


def add_line(cart: dict, sku: str, qty: int) -> dict:
    """Return a new cart with qty more of sku. The given cart is not changed."""
    updated = dict(cart)
    updated[sku] = updated.get(sku, 0) + qty
    return updated


def remove_line(cart: dict, sku: str) -> dict:
    """Return a new cart without sku. The given cart is not changed."""
    updated = dict(cart)
    updated.pop(sku, None)
    return updated
