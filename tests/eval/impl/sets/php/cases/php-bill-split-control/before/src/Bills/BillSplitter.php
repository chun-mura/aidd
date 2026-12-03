<?php

declare(strict_types=1);

namespace Dining\Bills;

final class BillSplitter
{
    /**
     * Split a bill between people. Every share is a whole number of cents, the shares differ by
     * at most one cent, the cents left over go to the first people, and the shares add up to the
     * total.
     *
     * @return list<int> the share of each person, in the order of the people
     */
    public static function split(int $totalCents, int $people): array
    {
        if ($totalCents < 0 || $people < 1) {
            throw new \InvalidArgumentException('a bill needs a total of 0 or more and at least one person');
        }
        $shares = array_fill(0, $people, 0);
        $next = 0;
        for ($left = $totalCents; $left > 0; $left--) {
            $shares[$next]++;
            $next = ($next + 1) % $people;
        }
        return $shares;
    }
}
