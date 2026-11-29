/** Trim and lowercase tags, drop empty ones, and keep the first occurrence of each. */
export function normalizeTags(input: string[] | null | undefined): string[] {
  if (input === null || input === undefined) {
    return [];
  }
  const result: string[] = [];
  for (let i = 0; i < input.length; i++) {
    const tag = input[i].trim().toLowerCase();
    if (tag.length === 0) {
      continue;
    }
    if (result.indexOf(tag) === -1) {
      result.push(tag);
    }
  }
  return result;
}

/** True when at least one wanted tag is in the list. */
export function hasAnyTag(tags: string[], wanted: string[]): boolean {
  return wanted.filter((w) => tags.indexOf(w) !== -1).length > 0;
}
