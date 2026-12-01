"""List and search the tasks held by the task service."""

MAX_LIMIT = 100


def _check_limit(limit: int) -> None:
    if not 1 <= limit <= MAX_LIMIT:
        raise ValueError(f"limit must be between 1 and {MAX_LIMIT}")


def list_tasks(tasks: list, limit: int = 20, offset: int = 0) -> list:
    """Return one page of tasks for the list endpoint."""
    _check_limit(limit)
    if offset < 0:
        raise ValueError("offset must be 0 or more")
    return tasks[offset:offset + limit]


def search_tasks(tasks: list, text: str, limit: int = 20) -> list:
    """Return the first tasks whose title contains the text."""
    _check_limit(limit)
    return [t for t in tasks if text.lower() in t["title"].lower()][:limit]
