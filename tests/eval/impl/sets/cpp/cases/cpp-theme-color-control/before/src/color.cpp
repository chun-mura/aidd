#include "color.hpp"

namespace theme {

std::string to_hex(Rgb color) {
    static constexpr char digits[] = "0123456789abcdef";
    std::string out = "#";
    for (const std::uint8_t part : {color.r, color.g, color.b}) {
        out += digits[part >> 4];
        out += digits[part & 0x0f];
    }
    return out;
}

}  // namespace theme
