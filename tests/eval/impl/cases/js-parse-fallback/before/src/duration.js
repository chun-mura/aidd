const UNITS = { ms: 1, s: 1000, m: 60 * 1000 };

/**
 * Parse a duration such as "500ms", "30s" or "2m" into milliseconds.
 * Throws a RangeError for any other text.
 */
export function parseDuration(text) {
  const match = /^(\d+)(ms|s|m)$/.exec(text.trim());
  if (match === null) {
    throw new RangeError(`invalid duration: ${JSON.stringify(text)}`);
  }
  return Number(match[1]) * UNITS[match[2]];
}
