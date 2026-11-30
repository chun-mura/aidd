/** Render rows as " | "-joined cells, cutting each line to `opts.width` with "…". */
export function formatTable(rows, opts) {
  return rows
    .map((cells) => {
      const line = cells.join(" | ");
      return line.length > opts.width ? `${line.slice(0, opts.width - 1)}…` : line;
    })
    .join("\n");
}
