import { test } from "node:test";
import assert from "node:assert/strict";

import { formatDuration, formatTotal } from "../src/duration.ts";

test("formatDuration shows hours and zero-padded minutes", () => {
  assert.equal(formatDuration(3900), "1h 05m");
  assert.equal(formatDuration(7199), "1h 59m");
});

test("formatDuration shows minutes only under an hour", () => {
  assert.equal(formatDuration(0), "0m");
  assert.equal(formatDuration(359), "5m");
});

test("formatDuration rejects negative and fractional seconds", () => {
  for (const s of [-1, 1.5, Number.NaN]) {
    assert.throws(() => formatDuration(s), RangeError);
  }
});

test("formatTotal adds the jobs up", () => {
  assert.equal(formatTotal([1800, 2100]), "1h 05m");
});
