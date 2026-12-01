/** Survey scores are integers from 0 to 100. */
export function average(scores: readonly number[]): number {
  if (scores.length === 0) {
    throw new RangeError("no scores");
  }
  return scores.reduce((sum, s) => sum + s, 0) / scores.length;
}
