#include "latency.hpp"

#include <algorithm>

namespace metrics {

Summary summarize(std::vector<std::int64_t> samples_us) {
    Summary summary;
    if (samples_us.empty()) {
        return summary;
    }
    std::sort(samples_us.begin(), samples_us.end());
    summary.count = samples_us.size();
    for (const auto sample : samples_us) {
        summary.total_us += sample;
    }
    summary.max_us = samples_us.back();
    summary.median_us = samples_us[(samples_us.size() - 1) / 2];
    return summary;
}

}  // namespace metrics
