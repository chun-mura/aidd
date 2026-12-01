import { open } from "node:fs/promises";

/** Every log file starts with these four bytes. */
export const MAGIC = "LOG1";

/** Return up to `length` bytes from the start of the file. */
export async function readPrefix(path: string, length: number): Promise<Buffer> {
  const handle = await open(path, "r");
  try {
    const buf = Buffer.alloc(length);
    const { bytesRead } = await handle.read(buf, 0, length, 0);
    return buf.subarray(0, bytesRead);
  } finally {
    await handle.close();
  }
}

/** True when the file starts with MAGIC. */
export async function isLogFile(path: string): Promise<boolean> {
  const prefix = await readPrefix(path, MAGIC.length);
  return prefix.toString("latin1") === MAGIC;
}
