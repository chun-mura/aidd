"""Summarize a practice log into whole minutes per day."""


def daily_minutes(entries: list[dict]) -> dict[str, int]:
    """Return {day: minutes} in the order the days first appear."""
    totals: dict[str, int] = {}
    for entry in entries:
        if entry["seconds"] < 0:
            raise ValueError("seconds must not be negative")
        totals[entry["day"]] = totals.get(entry["day"], 0) + entry["seconds"]
    return {day: round(seconds / 60) for day, seconds in totals.items()}
