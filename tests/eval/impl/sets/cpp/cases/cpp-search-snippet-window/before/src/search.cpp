#include "search.hpp"

namespace docs {

std::optional<std::size_t> find_term(std::string_view text, std::string_view term) {
    if (term.empty()) {
        return std::nullopt;
    }
    const auto pos = text.find(term);
    if (pos == std::string_view::npos) {
        return std::nullopt;
    }
    return pos;
}

}  // namespace docs
