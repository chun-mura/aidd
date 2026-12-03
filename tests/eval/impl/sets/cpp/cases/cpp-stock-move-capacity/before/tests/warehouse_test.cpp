#include "../src/warehouse.hpp"

#include <cstdio>
#include <stdexcept>

namespace {

int failures = 0;

void check(bool ok, const char* what) {
    if (!ok) {
        std::fprintf(stderr, "FAIL: %s\n", what);
        ++failures;
    }
}

template <typename Error, typename F>
bool throws(F f) {
    try {
        f();
    } catch (const Error&) {
        return true;
    }
    return false;
}

}  // namespace

int main() {
    stock::Warehouse w;
    w.add_bin("A-1");
    w.add_bin("B-2");
    w.receive("A-1", 40);
    w.move("A-1", "B-2", 15);
    check(w.quantity("A-1") == 25 && w.quantity("B-2") == 15, "a move");
    check(throws<std::invalid_argument>([&] { w.move("A-1", "B-2", 26); }), "not enough stock");
    check(throws<std::invalid_argument>([&] { w.move("A-1", "B-2", 0); }), "nothing to move");
    check(throws<std::out_of_range>([&] { w.move("Z-9", "B-2", 1); }), "an unknown source");
    check(w.quantity("A-1") == 25 && w.quantity("B-2") == 15, "failed moves change nothing");
    check(w.total() == 40, "the total");
    if (failures != 0) {
        return 1;
    }
    std::puts("warehouse_test: ok");
    return 0;
}
