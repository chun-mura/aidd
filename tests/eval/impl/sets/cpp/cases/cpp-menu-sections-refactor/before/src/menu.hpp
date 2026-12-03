#pragma once

#include <cstddef>
#include <deque>
#include <string>
#include <string_view>
#include <vector>

namespace cafe {

struct Item {
    std::string name;
    int price_yen;
};

struct Section {
    std::string title;
    std::vector<Item> items;

    void add(std::string name, int price_yen);
};

class Menu {
public:
    Section& add_section(std::string title);
    const Section* find(std::string_view title) const;
    std::size_t item_count() const;

private:
    std::deque<Section> sections_;
};

// The menu printed for the lunch hours.
Menu build_lunch_menu();

}  // namespace cafe
