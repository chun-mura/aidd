import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

import { DEFAULTS, loadConfig } from "../src/config.ts";

function writeConfig(text: string): string {
  const path = join(mkdtempSync(join(tmpdir(), "config-")), "config.json");
  writeFileSync(path, text);
  return path;
}

test("loadConfig fills missing keys from DEFAULTS", () => {
  const config = loadConfig(writeConfig('{"port": 8080, "workers": 4}'));
  assert.deepEqual(config, { port: 8080, workers: 4, logLevel: DEFAULTS.logLevel });
});
