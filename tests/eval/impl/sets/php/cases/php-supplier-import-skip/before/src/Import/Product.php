<?php

declare(strict_types=1);

namespace Store\Import;

final class Product
{
    private function __construct(
        public readonly string $sku,
        public readonly string $name,
        public readonly int $priceCents,
    ) {
    }

    /** @param array<string, mixed> $row one decoded line of the supplier's file */
    public static function fromRow(array $row): self
    {
        $sku = $row['sku'] ?? null;
        $name = $row['name'] ?? null;
        $price = $row['price_cents'] ?? null;
        if (!is_string($sku) || $sku === '' || !is_string($name) || !is_int($price) || $price < 0) {
            throw new \InvalidArgumentException('a row needs a sku, a name and a price_cents of 0 or more');
        }
        return new self($sku, $name, $price);
    }
}
