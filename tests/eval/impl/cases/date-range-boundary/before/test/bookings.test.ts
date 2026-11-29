import { test } from "node:test";
import assert from "node:assert/strict";

import { daysIn } from "../src/bookings.ts";

test("daysIn counts a whole month", () => {
  assert.equal(daysIn({ from: "2026-03-01", to: "2026-03-31" }), 31);
});

test("daysIn counts a single day", () => {
  assert.equal(daysIn({ from: "2026-03-05", to: "2026-03-05" }), 1);
});
