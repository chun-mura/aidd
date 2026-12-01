/** Format a duration in seconds as H:MM:SS (hours are not padded). */
export function formatDuration(totalSeconds) {
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;
  let mm = String(minutes);
  if (mm.length < 2) {
    mm = "0" + mm;
  }
  let ss = String(seconds);
  if (ss.length < 2) {
    ss = "0" + ss;
  }
  return hours + ":" + mm + ":" + ss;
}

/** Join the non-empty parts with ", ", or return "-" when nothing is left. */
export function joinParts(parts) {
  let out = "";
  for (let i = 0; i < parts.length; i++) {
    if (parts[i] === "") {
      continue;
    }
    if (out !== "") {
      out += ", ";
    }
    out += parts[i];
  }
  return out === "" ? "-" : out;
}
