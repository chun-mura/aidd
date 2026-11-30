import { watch } from "node:fs";

/**
 * Call `onChange` with the file name whenever something in `dir` changes.
 * Returns a function that stops watching.
 */
export function watchDir(dir, onChange) {
  const watcher = watch(dir, (_event, filename) => onChange(filename));
  return () => watcher.close();
}
