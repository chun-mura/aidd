import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, writeFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { isLogFile, readPrefix } from "../src/logfile.ts";

async function withFile(body: Buffer, check: (path: string) => Promise<void>): Promise<void> {
  const dir = await mkdtemp(join(tmpdir(), "logfile-"));
  try {
    const path = join(dir, "a.log");
    await writeFile(path, body);
    await check(path);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

test("readPrefix returns the first bytes", async () => {
  await withFile(Buffer.from("LOG1rest"), async (path) => {
    assert.deepEqual(await readPrefix(path, 4), Buffer.from("LOG1"));
  });
});

test("isLogFile checks the magic", async () => {
  await withFile(Buffer.from("LOG1rest"), async (path) => assert.equal(await isLogFile(path), true));
  await withFile(Buffer.from("PNG!rest"), async (path) => assert.equal(await isLogFile(path), false));
});
