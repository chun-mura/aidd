import os
import sqlite3
import tempfile
from contextlib import closing

from app.events import count_events


def make_db(directory, rows):
    path = os.path.join(directory, "events.db")
    with closing(sqlite3.connect(path)) as conn:
        conn.execute("CREATE TABLE events (day TEXT, ts INTEGER, kind TEXT)")
        conn.executemany("INSERT INTO events VALUES (?, ?, ?)", rows)
        conn.commit()
    return path


def test_count_events_of_a_day():
    with tempfile.TemporaryDirectory() as d:
        path = make_db(d, [("2026-11-01", 1, "open"), ("2026-11-01", 2, "close"), ("2026-11-02", 3, "open")])
        assert count_events(path, "2026-11-01") == 2
        assert count_events(path, "2026-11-03") == 0
