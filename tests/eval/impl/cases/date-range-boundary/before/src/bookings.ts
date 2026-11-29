export type Booking = { room: string; date: string; hours: number };

/**
 * A reporting period. `from` is the first day and `to` is the last day of
 * the period, both as YYYY-MM-DD.
 */
export type Period = { from: string; to: string };

const DAY_MS = 24 * 60 * 60 * 1000;

/** Number of calendar days the period covers. */
export function daysIn(period: Period): number {
  const from = Date.parse(`${period.from}T00:00:00Z`);
  const to = Date.parse(`${period.to}T00:00:00Z`);
  return Math.round((to - from) / DAY_MS) + 1;
}
