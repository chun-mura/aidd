#include "../src/attendance.hpp"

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
    using namespace std::chrono;
    gym::Attendance log;
    check(log.members().empty(), "nobody yet");
    log.check_in("mori", sys_days{2026y / 11 / 2});
    log.check_in("aoki", sys_days{2026y / 11 / 2});
    log.check_in("mori", sys_days{2026y / 11 / 3});
    check(log.members() == std::vector<std::string>{"aoki", "mori"}, "members by name");
    if (failures != 0) {
        return 1;
    }
    std::puts("attendance_test: ok");
    return 0;
}
