from app.cart import add_line, remove_line


def test_add_to_an_empty_cart():
    assert add_line({}, "A100", 2) == {"A100": 2}


def test_add_to_an_existing_line():
    assert add_line({"A100": 2}, "A100", 3) == {"A100": 5}


def test_the_given_cart_is_not_changed():
    cart = {"A100": 2}
    add_line(cart, "B200", 1)
    remove_line(cart, "A100")
    assert cart == {"A100": 2}


def test_remove_a_line():
    assert remove_line({"A100": 2, "B200": 1}, "A100") == {"B200": 1}
