#pragma once

#include <span>
#include <string>
#include <string_view>

namespace server {

struct Options {
    std::string host = "127.0.0.1";
};

// Reads the "--name=value" arguments of the server's command line.
// An unknown name or a bad value throws std::invalid_argument, so a typo
// in the service definition stops the server at startup.
Options parse_options(std::span<const std::string_view> args);

}  // namespace server
