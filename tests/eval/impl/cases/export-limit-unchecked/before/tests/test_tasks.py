import pytest

from app.tasks import list_tasks, search_tasks

TASKS = [{"id": i, "title": f"Task {i}", "status": "open" if i % 2 else "done"} for i in range(1, 8)]


def test_list_tasks_returns_a_page():
    assert [t["id"] for t in list_tasks(TASKS, limit=3, offset=2)] == [3, 4, 5]


def test_search_tasks_matches_the_title():
    assert [t["id"] for t in search_tasks(TASKS, "task 7")] == [7]


def test_list_tasks_rejects_a_bad_limit():
    with pytest.raises(ValueError):
        list_tasks(TASKS, limit=0)
    with pytest.raises(ValueError):
        list_tasks(TASKS, limit=101)
