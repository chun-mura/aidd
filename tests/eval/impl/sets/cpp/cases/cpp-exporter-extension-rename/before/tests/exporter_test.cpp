#include "../src/csv_exporter.hpp"
#include "../src/exporter.hpp"

#include <cstdio>

namespace {

int failures = 0;

void check(bool ok, const char* what) {
    if (!ok) {
        std::fprintf(stderr, "FAIL: %s\n", what);
        ++failures;
    }
}

// The first cell of each row, one per line.
class FirstColumn : public reports::Exporter {
public:
    std::string render(const std::vector<reports::Row>& rows) const override {
        std::string out;
        for (const auto& row : rows) {
            out += row.empty() ? "" : row.front();
            out += '\n';
        }
        return out;
    }
};

}  // namespace

int main() {
    const std::vector<reports::Row> rows = {{"region", "total"}, {"north", "120"}, {"south", "95"}};
    const reports::CsvExporter csv;
    check(csv.render(rows) == "region,total\nnorth,120\nsouth,95\n", "csv rows");
    check(csv.render({}).empty(), "no rows");

    const FirstColumn first;
    check(first.render(rows) == "region\nnorth\nsouth\n", "a custom exporter");
    check(reports::download_name(first, "regions") == "regions.txt", "the default extension");
    if (failures != 0) {
        return 1;
    }
    std::puts("exporter_test: ok");
    return 0;
}
