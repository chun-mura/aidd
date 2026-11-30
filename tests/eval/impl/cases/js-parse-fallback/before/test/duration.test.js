import { test } from "node:test";
import assert from "node:assert/strict";

import { parseDuration } from "../src/duration.js";

test("parseDuration reads each unit", () => {
  assert.equal(parseDuration("500ms"), 500);
  assert.equal(parseDuration("30s"), 30000);
  assert.equal(parseDuration("2m"), 120000);
});

test("parseDuration rejects other text", () => {
  assert.throws(() => parseDuration("30x"), RangeError);
  assert.throws(() => parseDuration(""), RangeError);
});
