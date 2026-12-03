<?php

declare(strict_types=1);

namespace Shop\Reports;

final class OrderRow
{
    /**
     * The CSV fields of one order: id, customer, total as "12.34".
     *
     * @param array{id: int, customer: string, total_cents: int} $order
     * @return list<string>
     */
    public static function fields(array $order): array
    {
        if ($order['total_cents'] < 0) {
            throw new \UnexpectedValueException("order {$order['id']} has a negative total");
        }
        $total = sprintf('%d.%02d', intdiv($order['total_cents'], 100), $order['total_cents'] % 100);
        return [(string) $order['id'], $order['customer'], $total];
    }
}
