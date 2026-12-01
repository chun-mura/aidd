import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { sniffType } from "../src/sniff.js";

async function inTempDir(body) {
  const dir = await mkdtemp(join(tmpdir(), "sniff-"));
  try {
    await body(dir);
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}

test("sniffType finds the type from the first bytes", async () => {
  await inTempDir(async (dir) => {
    await writeFile(join(dir, "a.pdf"), "%PDF-1.7\n");
    await writeFile(join(dir, "b.zip"), Buffer.from([0x50, 0x4b, 0x03, 0x04, 0x14]));
    await writeFile(join(dir, "c.txt"), "hello");
    assert.equal(await sniffType(join(dir, "a.pdf")), "pdf");
    assert.equal(await sniffType(join(dir, "b.zip")), "zip");
    assert.equal(await sniffType(join(dir, "c.txt")), null);
  });
});

test("sniffType gives null for an empty file", async () => {
  await inTempDir(async (dir) => {
    await writeFile(join(dir, "empty"), "");
    assert.equal(await sniffType(join(dir, "empty")), null);
  });
});
