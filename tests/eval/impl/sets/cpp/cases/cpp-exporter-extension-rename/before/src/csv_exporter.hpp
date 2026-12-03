#pragma once

#include "exporter.hpp"

namespace reports {

// Comma-separated values, one line per row. Cells are written as they are.
class CsvExporter : public Exporter {
public:
    virtual std::string render(const std::vector<Row>& rows) const {
        std::string out;
        for (const auto& row : rows) {
            for (std::size_t i = 0; i < row.size(); ++i) {
                if (i > 0) {
                    out += ',';
                }
                out += row[i];
            }
            out += '\n';
        }
        return out;
    }

    virtual std::string file_extension() const { return ".csv"; }
};

}  // namespace reports
