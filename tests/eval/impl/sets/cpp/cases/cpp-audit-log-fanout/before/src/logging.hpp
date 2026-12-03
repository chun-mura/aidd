#pragma once

#include <cstdio>
#include <string>
#include <string_view>

namespace audit {

// Appends lines to one file. The file stays open while the sink exists, and
// each line reaches the file before write returns.
class LogSink {
public:
    explicit LogSink(const std::string& path);
    ~LogSink();

    void write(std::string_view line);

private:
    std::FILE* file_;
};

}  // namespace audit
