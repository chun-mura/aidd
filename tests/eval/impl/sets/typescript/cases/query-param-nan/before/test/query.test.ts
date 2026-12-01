import { test } from "node:test";
import assert from "node:assert/strict";
import { QueryError, readPage } from "../src/query.ts";

const q = (s: string) => new URLSearchParams(s);

test("page defaults to 1", () => {
  assert.equal(readPage(q("")), 1);
});

test("page reads a positive integer", () => {
  assert.equal(readPage(q("page=3")), 3);
});

test("page rejects bad values", () => {
  for (const bad of ["page=0", "page=-2", "page=1.5", "page=abc"]) {
    assert.throws(() => readPage(q(bad)), QueryError);
  }
});
