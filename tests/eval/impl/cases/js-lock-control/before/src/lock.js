import { access } from "node:fs/promises";

/** True when some process holds the lock (the lock file exists). */
export async function isLocked(lockPath) {
  try {
    await access(lockPath);
    return true;
  } catch (err) {
    if (err.code === "ENOENT") {
      return false;
    }
    throw err;
  }
}
