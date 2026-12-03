<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Pricing/Money.php';

use Shop\Pricing\Money;

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "MoneyTest failed: {$what}\n");
        exit(1);
    }
}

check(Money::show(1234) === '12.34', 'dollars and cents');
check(Money::show(5) === '0.05', 'cents only');
check(Money::show(-5) === '-0.05', 'a refund');
check(Money::show(0) === '0.00', 'nothing');
check(Money::showTotal([1250, 99, -50]) === 'TOTAL 12.99', 'the total line');

echo "MoneyTest: ok\n";
