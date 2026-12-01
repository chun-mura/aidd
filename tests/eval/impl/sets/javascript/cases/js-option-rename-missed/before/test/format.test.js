import { test } from "node:test";
import assert from "node:assert/strict";

import { resolveOptions } from "../src/options.js";
import { formatTable } from "../src/table.js";
import { wrapText } from "../src/wrap.js";

test("resolveOptions fills the defaults", () => {
  assert.deepEqual(resolveOptions({}), { width: 80, indent: 0 });
});

test("wrapText breaks lines at the width", () => {
  const opts = resolveOptions({ width: 10 });
  assert.equal(wrapText("one two three four", opts), "one two\nthree four");
});

test("formatTable cuts long lines", () => {
  assert.equal(formatTable([["abc", "defgh"]], { width: 8 }), "abc | d…");
});
