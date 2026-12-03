#pragma once

#include <cstdint>
#include <string>

namespace theme {

struct Rgb {
    std::uint8_t r;
    std::uint8_t g;
    std::uint8_t b;

    bool operator==(const Rgb&) const = default;
};

// "#rrggbb" in lowercase, as stored in the theme files.
std::string to_hex(Rgb color);

}  // namespace theme
