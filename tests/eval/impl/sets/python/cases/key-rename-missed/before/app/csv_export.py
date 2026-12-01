"""Write rows as CSV text, capped at the configured row count."""


def export_csv(rows: list, settings: dict) -> str:
    limited = rows[: settings["max_rows"]]
    return "\n".join(",".join(str(value) for value in row) for row in limited)
