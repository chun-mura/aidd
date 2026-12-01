"""Read-only queries on the events database (SQLite)."""
import sqlite3
from contextlib import closing


def count_events(db_path: str, day: str) -> int:
    """Return how many events the day has."""
    with closing(sqlite3.connect(db_path)) as conn:
        (n,) = conn.execute("SELECT COUNT(*) FROM events WHERE day = ?", (day,)).fetchone()
    return n
