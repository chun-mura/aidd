#include "../src/color.hpp"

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
    using theme::Rgb;
    check(theme::to_hex(Rgb{0x1a, 0x2b, 0x3c}) == "#1a2b3c", "a color");
    check(theme::to_hex(Rgb{0, 0, 0}) == "#000000", "black");
    check(theme::to_hex(Rgb{255, 255, 255}) == "#ffffff", "white");
    if (failures != 0) {
        return 1;
    }
    std::puts("color_test: ok");
    return 0;
}
