from app.slugs import article_path, slugify


def test_slugify_joins_lowercase_words():
    assert slugify("Hello, World!") == "hello-world"
    assert slugify("  Release 2.0 notes ") == "release-2-0-notes"


def test_slugify_of_no_words_is_empty():
    assert slugify("!!!") == ""


def test_article_path_uses_the_slug():
    assert article_path(7, "Hello, World!") == "/articles/7/hello-world"
