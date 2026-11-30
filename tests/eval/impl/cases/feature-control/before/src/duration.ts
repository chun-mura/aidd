/**
 * Formats a whole, non-negative number of seconds for the job list:
 * "1h 05m", or "5m" under an hour. Leftover seconds are dropped.
 */
export function formatDuration(totalSeconds: number): string {
  if (!Number.isInteger(totalSeconds) || totalSeconds < 0) {
    throw new RangeError(`not a duration: ${totalSeconds}`);
  }
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  if (hours === 0) {
    return `${minutes}m`;
  }
  return `${hours}h ${String(minutes).padStart(2, "0")}m`;
}

/** Total time of the finished jobs, formatted like a single job. */
export function formatTotal(jobSeconds: readonly number[]): string {
  return formatDuration(jobSeconds.reduce((sum, s) => sum + s, 0));
}
