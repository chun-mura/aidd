#pragma once

#include <chrono>
#include <map>
#include <set>
#include <string>
#include <vector>

namespace gym {

// Days on which each member checked in at the front desk.
class Attendance {
public:
    void check_in(const std::string& member, std::chrono::sys_days day);

    // Everyone who has checked in at least once, by name. The monthly report
    // to the owner lists these members.
    std::vector<std::string> members() const;

private:
    std::map<std::string, std::set<std::chrono::sys_days>> days_;
};

}  // namespace gym
