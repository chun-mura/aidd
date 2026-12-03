#pragma once

#include <cstddef>
#include <cstdint>
#include <vector>

namespace metrics {

struct Summary {
    std::size_t count = 0;
    std::int64_t total_us = 0;
    std::int64_t max_us = 0;
    std::int64_t median_us = 0;

    bool operator==(const Summary&) const = default;
};

// Response times of one day, in microseconds. The median is the value at
// index (count - 1) / 2 in ascending order: the lower one of the middle two
// when the count is even. No samples give an all-zero summary.
Summary summarize(std::vector<std::int64_t> samples_us);

}  // namespace metrics
