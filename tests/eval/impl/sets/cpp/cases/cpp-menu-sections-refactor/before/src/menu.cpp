#include "menu.hpp"

#include <utility>

namespace cafe {

void Section::add(std::string name, int price_yen) {
    items.push_back(Item{std::move(name), price_yen});
}

Section& Menu::add_section(std::string title) {
    sections_.push_back(Section{std::move(title), {}});
    return sections_.back();
}

const Section* Menu::find(std::string_view title) const {
    for (const auto& section : sections_) {
        if (section.title == title) {
            return &section;
        }
    }
    return nullptr;
}

std::size_t Menu::item_count() const {
    std::size_t count = 0;
    for (const auto& section : sections_) {
        count += section.items.size();
    }
    return count;
}

Menu build_lunch_menu() {
    Menu menu;
    auto& mains = menu.add_section("Mains");
    auto& drinks = menu.add_section("Drinks");
    mains.add("Curry", 950);
    mains.add("Pasta", 1100);
    drinks.add("Coffee", 400);
    drinks.add("Tea", 380);
    return menu;
}

}  // namespace cafe
