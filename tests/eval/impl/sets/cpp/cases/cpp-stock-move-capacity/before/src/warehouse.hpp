#pragma once

#include <map>
#include <string>

namespace stock {

// Quantities of one product kept in named bins.
class Warehouse {
public:
    void add_bin(const std::string& bin);
    void receive(const std::string& bin, int qty);
    void move(const std::string& from, const std::string& to, int qty);
    int quantity(const std::string& bin) const;
    int total() const;

private:
    std::map<std::string, int> bins_;
};

}  // namespace stock
