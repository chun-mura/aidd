#include "../src/options.hpp"

#include <cstdio>
#include <initializer_list>
#include <stdexcept>
#include <string_view>
#include <vector>

namespace {

int failures = 0;

void check(bool ok, const char* what) {
    if (!ok) {
        std::fprintf(stderr, "FAIL: %s\n", what);
        ++failures;
    }
}

server::Options parse(std::initializer_list<std::string_view> args) {
    const std::vector<std::string_view> list(args);
    return server::parse_options(list);
}

bool rejected(std::initializer_list<std::string_view> args) {
    try {
        parse(args);
    } catch (const std::invalid_argument&) {
        return true;
    }
    return false;
}

}  // namespace

int main() {
    check(parse({}).host == "127.0.0.1", "the default host");
    check(parse({"--host=0.0.0.0"}).host == "0.0.0.0", "a host");
    check(rejected({"--host="}), "an empty host");
    check(rejected({"--hots=0.0.0.0"}), "an unknown option");
    if (failures != 0) {
        return 1;
    }
    std::puts("options_test: ok");
    return 0;
}
