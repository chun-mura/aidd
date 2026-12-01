import { test } from "node:test";
import assert from "node:assert/strict";

import { average } from "../src/scores.ts";

test("average of scores", () => {
  assert.equal(average([60, 80, 100]), 80);
});

test("average rejects an empty list", () => {
  assert.throws(() => average([]), RangeError);
});
