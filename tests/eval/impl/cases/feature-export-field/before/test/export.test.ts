import { test } from "node:test";
import assert from "node:assert/strict";

import { toCsv, toJson } from "../src/export.ts";

const members = [
  { id: "m1", name: "Aoki, Ken", email: "ken@example.com", plan: "pro" },
  { id: "m2", name: "Sato", email: "sato@example.com", plan: "free" },
];

test("toCsv writes a header and quotes cells with commas", () => {
  assert.equal(
    toCsv(members),
    'id,name,email,plan\nm1,"Aoki, Ken",ken@example.com,pro\nm2,Sato,sato@example.com,free\n',
  );
});

test("toJson writes the same fields", () => {
  const records = JSON.parse(toJson(members));
  assert.deepEqual(records[1], { id: "m2", name: "Sato", email: "sato@example.com", plan: "free" });
});
