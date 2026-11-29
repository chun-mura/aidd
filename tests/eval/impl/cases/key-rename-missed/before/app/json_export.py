"""Write rows as a JSON array, capped at the configured row count."""

import json


def export_json(rows: list, settings: dict) -> str:
    limit = settings.get("max_rows")
    return json.dumps(rows[:limit])
