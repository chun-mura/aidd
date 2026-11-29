"""Entry point of the export command."""

from app.csv_export import export_csv
from app.json_export import export_json
from app.settings import build_settings


def run_export(rows: list, raw_config: dict) -> str:
    settings = build_settings(raw_config)
    if settings["format"] == "json":
        return export_json(rows, settings)
    return export_csv(rows, settings)
