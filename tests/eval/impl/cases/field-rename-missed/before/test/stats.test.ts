import { test } from "node:test";
import assert from "node:assert/strict";
import { totalViewTime } from "../src/stats.ts";

test("totalViewTime adds the durations", () => {
  const lines = ['{"path":"/a","duration_ms":100}', '{"path":"/b","duration_ms":250}'];
  assert.equal(totalViewTime(lines), 350);
});
