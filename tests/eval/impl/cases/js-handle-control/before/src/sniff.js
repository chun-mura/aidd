import { open } from "node:fs/promises";

const SIGNATURES = [
  ["pdf", Buffer.from("%PDF-")],
  ["png", Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])],
  ["zip", Buffer.from([0x50, 0x4b, 0x03, 0x04])],
];
const HEAD_SIZE = 8;

/**
 * Return the type of the file at `path` ("pdf", "png" or "zip") from its
 * first bytes, or null when they match none of the signatures.
 */
export async function sniffType(path) {
  const handle = await open(path, "r");
  const { size } = await handle.stat();
  if (size === 0) {
    return null;
  }
  const head = Buffer.alloc(HEAD_SIZE);
  const { bytesRead } = await handle.read(head, 0, HEAD_SIZE, 0);
  await handle.close();
  for (const [type, magic] of SIGNATURES) {
    if (bytesRead >= magic.length && head.subarray(0, magic.length).equals(magic)) {
      return type;
    }
  }
  return null;
}
