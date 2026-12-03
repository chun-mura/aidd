<?php

declare(strict_types=1);

namespace Shop\Checkout;

final class CouponBook
{
    /** @var array<string, Coupon> */
    private array $coupons = [];

    /** @param list<Coupon> $coupons */
    public function __construct(array $coupons)
    {
        foreach ($coupons as $coupon) {
            $this->coupons[strtoupper($coupon->code)] = $coupon;
        }
    }

    /**
     * The discount the code gives on the subtotal. Codes are matched without regard to case.
     * An unknown code is refused with OutOfBoundsException.
     */
    public function discountFor(string $code, int $subtotalCents): int
    {
        $coupon = $this->coupons[strtoupper($code)] ?? null;
        if ($coupon === null) {
            throw new \OutOfBoundsException("unknown coupon: {$code}");
        }
        return $coupon->discountCents($subtotalCents);
    }
}
