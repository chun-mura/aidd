/**
 * Resolve the user's layout settings into the options object that every
 * formatter (wrapText in src/wrap.js, formatTable in src/table.js) receives.
 */
export function resolveOptions(raw = {}) {
  return {
    width: Number(raw.width ?? 80),
    indent: Number(raw.indent ?? 0),
  };
}
