#include "../src/menu.hpp"

#include <cstdio>

namespace {

int failures = 0;

void check(bool ok, const char* what) {
    if (!ok) {
        std::fprintf(stderr, "FAIL: %s\n", what);
        ++failures;
    }
}

}  // namespace

int main() {
    cafe::Menu menu;
    menu.add_section("Soups").add("Miso", 300);
    menu.add_section("Sides").add("Rice", 200);
    const auto* soups = menu.find("Soups");
    check(soups != nullptr && soups->items.size() == 1, "a section by title");
    check(soups != nullptr && soups->items.front().price_yen == 300, "an item's price");
    check(menu.item_count() == 2, "all items");
    if (failures != 0) {
        return 1;
    }
    std::puts("menu_test: ok");
    return 0;
}
