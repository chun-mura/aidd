import { test } from "node:test";
import assert from "node:assert/strict";

import { batchCount } from "../src/batches.js";

test("batchCount rounds up for a partial batch", () => {
  assert.equal(batchCount(1001, 500), 3);
  assert.equal(batchCount(0, 500), 0);
});

test("batchCount rejects sizes the provider refuses", () => {
  assert.throws(() => batchCount(10, 0), RangeError);
  assert.throws(() => batchCount(10, 501), RangeError);
});
