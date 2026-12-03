<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Checkout/Coupon.php';
require_once __DIR__ . '/../src/Checkout/CouponBook.php';

use Shop\Checkout\Coupon;
use Shop\Checkout\CouponBook;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "CouponBookTest failed: {$what}\n");
        exit(1);
    }
}

function book(): CouponBook
{
    return new CouponBook([new Coupon('WINTER10', 10, '2026-12-31')]);
}

check(book()->discountFor('winter10', 4990) === 499, 'ten percent, rounded down');

try {
    book()->discountFor('SUMMER', 4990);
    check(false, 'an unknown code was accepted');
} catch (OutOfBoundsException) {
}

echo "CouponBookTest: ok\n";
