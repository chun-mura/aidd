import { readFileSync } from "node:fs";

export type Config = { port: number; workers: number; logLevel: string };

// Values for local development. The deploy step writes config.json on every
// production host, so production always runs on the values in that file.
export const DEFAULTS: Readonly<Config> = Object.freeze({
  port: 3000,
  workers: 1,
  logLevel: "debug",
});

/** Read config.json and fill the keys it leaves out from DEFAULTS. */
export function loadConfig(path: string): Config {
  const parsed = JSON.parse(readFileSync(path, "utf8"));
  return { ...DEFAULTS, ...parsed };
}
