import { test } from "node:test";
import assert from "node:assert/strict";

import { maxUnitCents, quantityBySku, subtotalCents } from "../src/cart.js";

const lines = [
  { sku: "pen", qty: 2, unitCents: 150 },
  { sku: "ink", qty: 1, unitCents: 900 },
  { sku: "pen", qty: 1, unitCents: 150 },
];

test("subtotalCents adds every line", () => {
  assert.equal(subtotalCents(lines), 1350);
});

test("quantityBySku merges lines of the same SKU", () => {
  assert.deepEqual(quantityBySku(lines), { pen: 3, ink: 1 });
});

test("maxUnitCents finds the highest unit price", () => {
  assert.equal(maxUnitCents(lines), 900);
});
