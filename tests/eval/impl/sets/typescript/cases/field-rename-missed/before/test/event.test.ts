import { test } from "node:test";
import assert from "node:assert/strict";
import { decodeEvent, encodeEvent } from "../src/event.ts";
import { averageByPath } from "../src/summary.ts";

test("an event survives encode and decode", () => {
  const e = { path: "/home", durationMs: 1200 };
  assert.deepEqual(decodeEvent(encodeEvent(e)), e);
});

test("averageByPath averages per path", () => {
  const lines = [
    encodeEvent({ path: "/a", durationMs: 100 }),
    encodeEvent({ path: "/a", durationMs: 300 }),
    encodeEvent({ path: "/b", durationMs: 50 }),
  ];
  assert.deepEqual(averageByPath(lines), new Map([["/a", 200], ["/b", 50]]));
});
