<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Import/Product.php';
require_once __DIR__ . '/../src/Import/ProductImporter.php';

use Store\Import\ProductImporter;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "ProductImporterTest failed: {$what}\n");
        exit(1);
    }
}

$products = (new ProductImporter())->import([
    '{"sku": "TEA-01", "name": "Sencha 100 g", "price_cents": 1280}',
    '',
    '{"sku": "TEA-02", "name": "Hojicha 100 g", "price_cents": 980}',
]);
check(count($products) === 2, 'two products');
check($products[1]->sku === 'TEA-02' && $products[1]->priceCents === 980, 'the second product');

echo "ProductImporterTest: ok\n";
