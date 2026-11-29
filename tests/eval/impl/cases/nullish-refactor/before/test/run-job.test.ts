import { test } from "node:test";
import assert from "node:assert/strict";
import { DEFAULTS, resolveOptions, runJob } from "../src/run-job.ts";

function failing(times: number) {
  let calls = 0;
  const job = async () => {
    calls++;
    if (calls <= times) throw new Error("boom");
    return "ok";
  };
  return { job, calls: () => calls };
}

test("missing options use the defaults", () => {
  assert.deepEqual(resolveOptions(), DEFAULTS);
});

test("retries a failing job until it succeeds", async () => {
  const { job, calls } = failing(2);
  const waits: number[] = [];
  assert.equal(await runJob(job, { retries: 2, delayMs: 0 }, async (ms) => { waits.push(ms); }), "ok");
  assert.equal(calls(), 3);
  assert.deepEqual(waits, [0, 0]);
});

test("gives up after the last retry", async () => {
  const { job, calls } = failing(5);
  await assert.rejects(runJob(job, { retries: 1, delayMs: 10 }, async () => {}), /boom/);
  assert.equal(calls(), 2);
});
