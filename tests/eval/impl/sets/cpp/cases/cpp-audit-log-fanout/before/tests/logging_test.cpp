#include "../src/logging.hpp"

#include <cstdio>
#include <fstream>
#include <sstream>
#include <stdexcept>
#include <string>

namespace {

int failures = 0;

void check(bool ok, const char* what) {
    if (!ok) {
        std::fprintf(stderr, "FAIL: %s\n", what);
        ++failures;
    }
}

std::string read_file(const std::string& path) {
    std::ifstream in(path);
    std::ostringstream out;
    out << in.rdbuf();
    return out.str();
}

}  // namespace

int main() {
    const std::string path = "logging_test_sink.log";
    std::remove(path.c_str());
    {
        audit::LogSink sink(path);
        sink.write("login alice");
        check(read_file(path) == "login alice\n", "a line is in the file right away");
        sink.write("logout alice");
    }
    check(read_file(path) == "login alice\nlogout alice\n", "lines in order");
    bool threw = false;
    try {
        audit::LogSink missing("no-such-dir/x.log");
    } catch (const std::runtime_error&) {
        threw = true;
    }
    check(threw, "a file that cannot be opened");
    std::remove(path.c_str());
    if (failures != 0) {
        return 1;
    }
    std::puts("logging_test: ok");
    return 0;
}
