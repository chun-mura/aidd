import { test } from "node:test";
import assert from "node:assert/strict";

import { formatDuration, joinParts } from "../src/format.js";

test("formatDuration pads minutes and seconds", () => {
  assert.equal(formatDuration(3725), "1:02:05");
  assert.equal(formatDuration(59), "0:00:59");
});

test("joinParts skips empty parts", () => {
  assert.equal(joinParts(["a", "", "b"]), "a, b");
});
