#pragma once

#include <string>
#include <string_view>
#include <vector>

namespace reports {

using Row = std::vector<std::string>;

// Turns report rows into the text of one download.
class Exporter {
public:
    virtual ~Exporter() = default;

    virtual std::string render(const std::vector<Row>& rows) const = 0;

    // Appended to the report name to make the download's file name.
    virtual std::string file_extension() const { return ".txt"; }
};

// "sales" with a CSV exporter becomes "sales.csv".
inline std::string download_name(const Exporter& exporter, std::string_view report) {
    return std::string(report) + exporter.file_extension();
}

}  // namespace reports
