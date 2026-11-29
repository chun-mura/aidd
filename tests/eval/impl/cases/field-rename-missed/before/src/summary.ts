import { decodeEvent } from "./event.ts";

// Average view time per path, for the dashboard.
export function averageByPath(lines: string[]): Map<string, number> {
  const sums = new Map<string, { total: number; count: number }>();
  for (const line of lines) {
    const e = decodeEvent(line);
    const s = sums.get(e.path) ?? { total: 0, count: 0 };
    s.total += e.durationMs;
    s.count += 1;
    sums.set(e.path, s);
  }
  const out = new Map<string, number>();
  for (const [path, s] of sums) out.set(path, s.total / s.count);
  return out;
}
