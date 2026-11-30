/** Wrap the text at spaces so that no line is longer than `opts.width`. */
export function wrapText(text, opts) {
  const prefix = " ".repeat(opts.indent);
  const lines = [];
  let line = "";
  for (const word of text.split(/\s+/).filter(Boolean)) {
    const next = line === "" ? prefix + word : `${line} ${word}`;
    if (next.length > opts.width && line !== "") {
      lines.push(line);
      line = prefix + word;
    } else {
      line = next;
    }
  }
  if (line !== "") lines.push(line);
  return lines.join("\n");
}
