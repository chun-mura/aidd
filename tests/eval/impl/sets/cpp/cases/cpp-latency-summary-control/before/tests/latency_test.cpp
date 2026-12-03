#include "../src/latency.hpp"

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
    using metrics::Summary;
    using metrics::summarize;
    check(summarize({}) == Summary{}, "no samples");
    check(summarize({700}) == Summary{1, 700, 700, 700}, "one sample");
    check(summarize({900, 100, 500}) == Summary{3, 1500, 900, 500}, "an odd count");
    check(summarize({400, 100, 300, 200}) == Summary{4, 1000, 400, 200}, "an even count");
    if (failures != 0) {
        return 1;
    }
    std::puts("latency_test: ok");
    return 0;
}
