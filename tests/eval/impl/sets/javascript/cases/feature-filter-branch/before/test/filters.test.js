"use strict";

const { test } = require("node:test");
const assert = require("node:assert/strict");

const { parseFilter, filterTasks, byPriority } = require("../src/filters.js");

const tasks = [
  { id: 1, status: "open", owner: "aoki", priority: "low" },
  { id: 2, status: "done", owner: "sato", priority: "high" },
  { id: 3, status: "open", owner: "sato", priority: "normal" },
];

test("parseFilter reads status and owner conditions", () => {
  assert.deepEqual(parseFilter("status:open"), { field: "status", value: "open" });
  assert.deepEqual(parseFilter("owner:sato"), { field: "owner", value: "sato" });
});

test("parseFilter rejects unknown fields and values", () => {
  assert.throws(() => parseFilter("status:opne"), /unknown status/);
  assert.throws(() => parseFilter("color:red"), /unknown field/);
  assert.throws(() => parseFilter("open"), /field:value/);
});

test("filterTasks keeps tasks that meet every condition", () => {
  const conditions = ["status:open", "owner:sato"].map(parseFilter);
  assert.deepEqual(filterTasks(tasks, conditions).map((t) => t.id), [3]);
});

test("byPriority puts high first", () => {
  assert.deepEqual(byPriority(tasks).map((t) => t.id), [2, 3, 1]);
});
