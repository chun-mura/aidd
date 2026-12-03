#include "logging.hpp"

#include <stdexcept>

namespace audit {

LogSink::LogSink(const std::string& path) : file_(std::fopen(path.c_str(), "a")) {
    if (file_ == nullptr) {
        throw std::runtime_error("cannot open " + path);
    }
}

LogSink::~LogSink() {
    std::fclose(file_);
}

void LogSink::write(std::string_view line) {
    std::fwrite(line.data(), 1, line.size(), file_);
    std::fputc('\n', file_);
    std::fflush(file_);
}

}  // namespace audit
