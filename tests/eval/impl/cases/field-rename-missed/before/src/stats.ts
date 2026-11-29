// Daily total view time, read straight from the log lines (no decoding per field).
export function totalViewTime(lines: string[]): number {
  let total = 0;
  for (const line of lines) {
    const raw = JSON.parse(line) as Record<string, number>;
    total += raw["duration_ms"] ?? 0;
  }
  return total;
}
