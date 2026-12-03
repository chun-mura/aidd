<?php

declare(strict_types=1);

namespace Shop\Pricing;

final class Money
{
    /** An amount in cents as printed on receipts: "12.34", "-0.05". */
    public static function show(int $cents): string
    {
        $sign = $cents < 0 ? '-' : '';
        $abs = abs($cents);
        return sprintf('%s%d.%02d', $sign, intdiv($abs, 100), $abs % 100);
    }

    /** @param list<int> $cents */
    public static function showTotal(array $cents): string
    {
        return 'TOTAL ' . self::show(array_sum($cents));
    }
}
