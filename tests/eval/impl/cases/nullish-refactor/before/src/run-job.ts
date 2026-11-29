/** Options for running a job that may fail. */
export type RunOptions = {
  /** How many times to retry after a failure. 0 runs the job once and never retries. */
  retries?: number;
  /** Milliseconds to wait before each retry. 0 retries at once. */
  delayMs?: number;
  /** Name shown in log lines. An empty name falls back to the default. */
  label?: string;
};

export const DEFAULTS = { retries: 3, delayMs: 500, label: "job" };

export function resolveOptions(opts: RunOptions = {}): Required<RunOptions> {
  return {
    retries: opts.retries === undefined ? DEFAULTS.retries : opts.retries,
    delayMs: opts.delayMs === undefined ? DEFAULTS.delayMs : opts.delayMs,
    label: opts.label === undefined || opts.label === "" ? DEFAULTS.label : opts.label,
  };
}

const wait = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

export async function runJob<T>(job: () => Promise<T>, opts: RunOptions = {}, sleep = wait): Promise<T> {
  const { retries, delayMs } = resolveOptions(opts);
  for (let attempt = 0; ; attempt++) {
    try {
      return await job();
    } catch (err) {
      if (attempt >= retries) throw err;
      await sleep(delayMs);
    }
  }
}
