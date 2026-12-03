#pragma once

#include <cstddef>
#include <optional>
#include <string_view>

namespace docs {

// Position of the first occurrence of term in text. Case-sensitive.
// Returns nothing when term is empty or does not occur.
std::optional<std::size_t> find_term(std::string_view text, std::string_view term);

}  // namespace docs
