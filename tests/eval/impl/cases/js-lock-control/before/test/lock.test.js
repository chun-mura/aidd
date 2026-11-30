import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { isLocked } from "../src/lock.js";

async function inTempDir(body) {
  const dir = await mkdtemp(join(tmpdir(), "lock-"));
  try {
    await body(dir);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

test("isLocked follows the lock file", async () => {
  await inTempDir(async (dir) => {
    const lockPath = join(dir, "job.lock");
    assert.equal(await isLocked(lockPath), false);
    await writeFile(lockPath, "1");
    assert.equal(await isLocked(lockPath), true);
  });
});
