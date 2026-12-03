<?php

declare(strict_types=1);

namespace Shop\Reports;

/**
 * Writes the day's orders to orders.csv in the export directory, where the accounting system
 * picks the file up in the morning. Cron starts a new process for each night's run.
 */
final class NightlyExport
{
    public function __construct(private readonly string $dir)
    {
    }

    /**
     * @param iterable<array{id: int, customer: string, total_cents: int}> $orders
     * @return int the number of orders written
     */
    public function run(iterable $orders): int
    {
        $tmp = $this->dir . '/orders.csv.tmp';
        $out = fopen($tmp, 'w');
        if ($out === false) {
            throw new \RuntimeException("cannot write {$tmp}");
        }
        $count = 0;
        foreach ($orders as $order) {
            fputcsv($out, OrderRow::fields($order), escape: '');
            $count++;
        }
        fclose($out);
        rename($tmp, $this->dir . '/orders.csv');
        return $count;
    }
}
