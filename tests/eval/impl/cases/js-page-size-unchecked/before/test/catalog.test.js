import { test } from "node:test";
import assert from "node:assert/strict";

import { listProducts } from "../src/catalog.js";

const products = [
  { id: 1, name: "Blue Pen" },
  { id: 2, name: "Red Pen" },
  { id: 3, name: "Notebook" },
];

test("listProducts returns one page", () => {
  assert.deepEqual(listProducts(products, { page: 2, pageSize: 2 }).map((p) => p.id), [3]);
});

test("listProducts rejects pages it does not serve", () => {
  assert.throws(() => listProducts(products, { page: 0 }), RangeError);
  assert.throws(() => listProducts(products, { pageSize: 51 }), RangeError);
});
