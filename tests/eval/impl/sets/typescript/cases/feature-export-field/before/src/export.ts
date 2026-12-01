export type Member = { id: string; name: string; email: string; plan: string };

/**
 * Fields of a member export, in column order. The CSV and the JSON export
 * both write exactly these fields, so an admin can switch formats without
 * losing data.
 */
export const EXPORT_FIELDS = ["id", "name", "email", "plan"] as const;

type ExportField = (typeof EXPORT_FIELDS)[number];

function csvCell(value: string): string {
  return /[",\n]/.test(value) ? `"${value.replaceAll('"', '""')}"` : value;
}

function fieldValue(member: Member, field: ExportField): string {
  return member[field];
}

export function toCsv(members: readonly Member[]): string {
  const lines = [EXPORT_FIELDS.join(",")];
  for (const m of members) {
    lines.push(EXPORT_FIELDS.map((f) => csvCell(fieldValue(m, f))).join(","));
  }
  return lines.join("\n") + "\n";
}

export function toJson(members: readonly Member[]): string {
  const records = members.map((m) =>
    Object.fromEntries(EXPORT_FIELDS.map((f) => [f, fieldValue(m, f)])),
  );
  return JSON.stringify(records);
}
