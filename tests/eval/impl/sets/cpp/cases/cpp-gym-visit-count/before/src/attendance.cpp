#include "attendance.hpp"

namespace gym {

void Attendance::check_in(const std::string& member, std::chrono::sys_days day) {
    days_[member].insert(day);
}

std::vector<std::string> Attendance::members() const {
    std::vector<std::string> names;
    names.reserve(days_.size());
    for (const auto& [name, days] : days_) {
        names.push_back(name);
    }
    return names;
}

}  // namespace gym
