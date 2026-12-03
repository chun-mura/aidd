<?php

declare(strict_types=1);

namespace Shop\Checkout;

final class Coupon
{
    /**
     * @param string $expires the last day the code can be used, "Y-m-d" in the shop's time zone
     */
    public function __construct(
        public readonly string $code,
        public readonly int $percentOff,
        public readonly string $expires,
    ) {
        if ($percentOff < 1 || $percentOff > 100) {
            throw new \InvalidArgumentException("percentOff out of range: {$percentOff}");
        }
    }

    /** The discount on a subtotal, rounded down to the cent. */
    public function discountCents(int $subtotalCents): int
    {
        return intdiv($subtotalCents * $this->percentOff, 100);
    }
}
