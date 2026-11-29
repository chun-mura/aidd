// One line of the page-view log: an event serialized as JSON.

export type ViewEvent = { path: string; durationMs: number };

export function encodeEvent(e: ViewEvent): string {
  return JSON.stringify({ path: e.path, duration_ms: e.durationMs });
}

export function decodeEvent(line: string): ViewEvent {
  const raw = JSON.parse(line);
  return { path: raw.path, durationMs: raw.duration_ms };
}
