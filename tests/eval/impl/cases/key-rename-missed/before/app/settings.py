"""Build the export settings from the parsed config file."""

DEFAULT_MAX_ROWS = 1000


def build_settings(raw: dict) -> dict:
    """Return the settings every exporter reads; each key is always present."""
    return {
        "format": raw.get("format", "csv"),
        "max_rows": int(raw.get("max_rows", DEFAULT_MAX_ROWS)),
    }
