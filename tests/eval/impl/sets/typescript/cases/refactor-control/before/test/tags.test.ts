import { test } from "node:test";
import assert from "node:assert/strict";
import { hasAnyTag, normalizeTags } from "../src/tags.ts";

test("normalizes and dedupes tags", () => {
  assert.deepEqual(normalizeTags([" Red", "blue ", "RED"]), ["red", "blue"]);
});

test("hasAnyTag finds a shared tag", () => {
  assert.equal(hasAnyTag(["red", "blue"], ["green", "blue"]), true);
  assert.equal(hasAnyTag(["red"], ["green"]), false);
});
