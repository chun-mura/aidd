#include "options.hpp"

#include <stdexcept>

namespace server {

Options parse_options(std::span<const std::string_view> args) {
    Options options;
    for (const auto arg : args) {
        if (arg.starts_with("--host=")) {
            const auto value = arg.substr(7);
            if (value.empty()) {
                throw std::invalid_argument("--host needs a value");
            }
            options.host = std::string(value);
        } else {
            throw std::invalid_argument("unknown option: " + std::string(arg));
        }
    }
    return options;
}

}  // namespace server
