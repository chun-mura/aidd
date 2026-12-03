#include "../src/search.hpp"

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
    using docs::find_term;
    check(find_term("release notes for 2.4", "notes") == 8u, "a word in the middle");
    check(find_term("notes", "notes") == 0u, "the whole text");
    check(!find_term("release notes", "Notes"), "case matters");
    check(!find_term("release notes", ""), "an empty term");
    check(!find_term("", "notes"), "an empty text");
    if (failures != 0) {
        return 1;
    }
    std::puts("search_test: ok");
    return 0;
}
