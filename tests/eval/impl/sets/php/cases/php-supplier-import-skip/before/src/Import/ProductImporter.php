<?php

declare(strict_types=1);

namespace Store\Import;

final class ProductImporter
{
    /**
     * Read the supplier's JSON Lines file: one product object per line. Blank lines are ignored.
     *
     * @param iterable<string> $lines
     * @return list<Product>
     */
    public function import(iterable $lines): array
    {
        $products = [];
        foreach ($lines as $line) {
            if (trim($line) === '') {
                continue;
            }
            $products[] = Product::fromRow(json_decode($line, true));
        }
        return $products;
    }
}
