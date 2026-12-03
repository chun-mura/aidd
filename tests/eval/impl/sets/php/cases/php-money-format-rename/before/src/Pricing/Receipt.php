<?php

declare(strict_types=1);

namespace Shop\Pricing;

final class Receipt
{
    /**
     * @param list<string> $names
     * @param list<int> $lineCents the price of each line, in the order of $names
     */
    public function __construct(
        private readonly array $names,
        private readonly array $lineCents,
    ) {
    }

    /** @return list<string> one printed line per item: the name, then the price on the right */
    public function lines(): array
    {
        $prices = array_map([Money::class, 'show'], $this->lineCents);
        return array_map(
            static fn (string $name, string $price): string => str_pad($name, 24) . str_pad($price, 10, ' ', STR_PAD_LEFT),
            $this->names,
            $prices,
        );
    }
}
