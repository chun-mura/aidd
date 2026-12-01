import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { watchDir } from "../src/watch.js";

async function inTempDir(body) {
  const dir = await mkdtemp(join(tmpdir(), "watch-"));
  try {
    await body(dir);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

test("watchDir reports a new file", async () => {
  await inTempDir(async (dir) => {
    const seen = new Promise((resolve) => {
      const stop = watchDir(dir, (name) => {
        if (name === "a.txt") {
          stop();
          resolve(name);
        }
      });
    });
    await writeFile(join(dir, "a.txt"), "x");
    assert.equal(await seen, "a.txt");
  });
});
