/** Read the search API's query parameters. */
export class QueryError extends Error {}

export function readPage(params: URLSearchParams): number {
  const raw = params.get("page");
  if (raw === null) return 1;
  const page = Number(raw);
  if (!Number.isInteger(page) || page < 1) {
    throw new QueryError("page must be a positive integer");
  }
  return page;
}
