"""URL slugs for article titles."""

import re

_NON_WORD = re.compile(r"[^a-z0-9]+")


def slugify(title: str) -> str:
    """URL slug for a title: its lowercase words joined by '-'."""
    words = [w for w in _NON_WORD.split(title.lower()) if w]
    return "-".join(words)


def article_path(article_id: int, title: str) -> str:
    """Path of an article page, as stored in links and sitemaps."""
    return f"/articles/{article_id}/{slugify(title)}"
