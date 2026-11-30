/** Total price of the order lines in cents. */
export function subtotalCents(lines) {
  let total = 0;
  for (const line of lines) {
    total += line.qty * line.unitCents;
  }
  return total;
}

/** Quantity per SKU, in the order each SKU first appears. */
export function quantityBySku(lines) {
  const result = {};
  for (const line of lines) {
    if (result[line.sku] === undefined) {
      result[line.sku] = 0;
    }
    result[line.sku] += line.qty;
  }
  return result;
}

/** The highest unit price in cents, or null for an empty order. */
export function maxUnitCents(lines) {
  if (lines.length === 0) {
    return null;
  }
  let max = lines[0].unitCents;
  for (let i = 1; i < lines.length; i++) {
    if (lines[i].unitCents > max) {
      max = lines[i].unitCents;
    }
  }
  return max;
}
