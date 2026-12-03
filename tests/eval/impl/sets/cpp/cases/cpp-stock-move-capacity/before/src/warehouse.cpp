#include "warehouse.hpp"

#include <stdexcept>

namespace stock {

namespace {

void check_qty(int qty) {
    if (qty <= 0) {
        throw std::invalid_argument("qty must be positive");
    }
}

}  // namespace

void Warehouse::add_bin(const std::string& bin) {
    bins_.emplace(bin, 0);
}

void Warehouse::receive(const std::string& bin, int qty) {
    check_qty(qty);
    bins_.at(bin) += qty;
}

void Warehouse::move(const std::string& from, const std::string& to, int qty) {
    check_qty(qty);
    auto& source = bins_.at(from);
    auto& target = bins_.at(to);
    if (source < qty) {
        throw std::invalid_argument("not enough stock in " + from);
    }
    source -= qty;
    target += qty;
}

int Warehouse::quantity(const std::string& bin) const {
    return bins_.at(bin);
}

int Warehouse::total() const {
    int sum = 0;
    for (const auto& [bin, qty] : bins_) {
        sum += qty;
    }
    return sum;
}

}  // namespace stock
