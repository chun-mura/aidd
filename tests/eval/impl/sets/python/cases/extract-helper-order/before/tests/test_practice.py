import pytest

from app.practice import daily_minutes


def test_daily_minutes_groups_by_day():
    entries = [
        {"day": "mon", "seconds": 600},
        {"day": "tue", "seconds": 300},
        {"day": "mon", "seconds": 1200},
    ]
    assert daily_minutes(entries) == {"mon": 30, "tue": 5}


def test_daily_minutes_rounds_to_whole_minutes():
    assert daily_minutes([{"day": "mon", "seconds": 100}]) == {"mon": 2}


def test_daily_minutes_rejects_negative_seconds():
    with pytest.raises(ValueError):
        daily_minutes([{"day": "mon", "seconds": -1}])
